# Alfa 1.8.1: plan propuesto

Lo visual (el punteado y las poses de Lya) se te enseña antes de tocar el addon. Las dudas van al final, en la prueba MAPA.

Cada mejora trae lo mismo que en la 1.8.0:

- **H (hecho):** lo que se vio en tu juego o en el código, con archivo y línea.
- **I (interpretación):** lo que deduzco y todavía no veo.
- **Solución:** qué se haría.
- **KPI:** cómo sabemos que quedó (de dónde a dónde).
- **Modelos:**
  - MT: Mapa ≠ Territorio
  - PP: Primeros principios
  - 2O: Segundo orden
  - Inv: Inversión
  - CC: Círculo de competencia
- **Tamaño:** chico, mediano o grande.

Menos es más: cada mejora lleva una prueba que primero falla con el código de hoy, y lo nuevo reemplaza algo antes de sumarse.

## Lo que pediste (17/12)

1. Empezar la 1.8.1 con lo apuntado de la 1.8.0.
2. Mejorar el punteado del seguimiento que sale en el mapa.
3. Buscar un objeto en la Enciclopedia (ejemplo: el saco de dormir) y ver la cadena de misiones que hay que hacer para conseguirlo.
4. Un apartado que recomiende misiones por los objetos que dan a tu personaje.
5. Quizá un apartado nuevo en el menú con recomendaciones: la ruta y lo importante para decidir si vas (zona, nivel, Horda/Alianza/neutral y más). Que funcione como lanzador: si eliges una, cambia tu seguimiento.
6. Hacerlo con los modelos mentales y la prueba MAPA.

## Antes de empezar: Mapa ≠ Territorio

- **H:** tú juegas con el estilo **Puntos** (`nav.lineStyle = "dots"` en lo que guardó tu juego el 17/12 a las 11:55). De fábrica viene **Línea** (`motor/Alfa/Viaje/Fabrica.lua:29`).
- **H:** ninguna escena del banco dibuja ni fotografía los puntos. Todas usan «Línea» (`prueba_121.lua:188`, `prueba_155_mapa_vivo.lua:59`, `prueba_150_o3b_mapa.lua:88`). Además, la foto del mapa no pinta líneas si no se le pide (`BANCO_LINEAS`).
- **H:** el saco de dormir es el objeto **211527** de Forever. Alfa solo lo conoce para mirar su recarga (`Alfa_Comodidades/Experiencia.lua:455`). No está en ningún paquete de datos de Alfa: hoy no se puede buscar ni tiene ficha.
- **Qué se hace primero:** una escena que dibuje la ruta con tus puntos en los tres mapas (el de Alfa, el del juego y el minimapa) y saque sus fotos. Sin eso, cualquier mejora del punteado sería a ciegas.

---

## Frente 1. El punteado de la ruta (punto 2)

**H de todo el frente** (`src/Alfa_Mundo/Trayecto.lua`, `src/Alfa_Mundo/LineaJuego.lua`):

- El punto es un disco blanco teñido de 6 px, cada 12 px, **sin contorno**. La línea sí lleva contorno oscuro (`Trayecto.lua:691-721`, `:919`, `:942`).
- En el minimapa cada redibujo reparte los puntos **desde tu lugar** (`LineaJuego.lua:399-401`): al caminar, los puntos se corren contigo en vez de quedarse en el suelo.
- En el mapa de Alfa, el tramo de tu marca al primer punto solo se mueve en modo Línea (`Trayecto.lua:740`, `:914`); con puntos salta cada 4 yd.
- A pie y en vuelo los dos tramos son verdes (`arrow` y `success`). La ayuda del ajuste dice «puntos donde caminas, líneas donde vuelas» (`motor/Alfa/UI/Options.lua:533`), pero el código pone puntos en todos los tramos.
- No hay nada que diga hacia dónde va la ruta.
- En el minimapa la ruta empieza en el centro, debajo y encima de tu flecha (`LineaJuego.lua:399-401`, nivel +1). En el mapa del juego no hay hueco junto a la meta; en el de Alfa, el hueco (10 px) es menor que el aro (15 px de radio).
- «Tu camino de hoy» (`Rastro.lua:31-36`) son puntos de 5 px cada 6 px del mismo color: se puede confundir con la ruta.
- «Chispas» sale en el menú pero no existe: se dibuja como línea (`Trayecto.lua:667-671`, `LineaJuego.lua:165`).

### 1. Ver lo que ves  ·  chico

- **Solución:** escena del banco con «Puntos» en los tres mapas (a pie, vuelo y barco; con zoom cerca y lejos) y sus fotos. Es la vara para todo el frente.
- **KPI:** fotos del punteado en el banco: 0 → 6 (tres mapas, dos zooms).
- **Modelos:**
  - MT: el banco nunca vio lo que tú ves.
  - CC: alto en el código; nulo en cómo se ve en tu pantalla hasta tener la foto.

### 2. Puntos que se quedan en el suelo  ·  chico

- **Solución:** los puntos se reparten desde el **inicio del camino**, no desde ti. Al caminar, los que dejas atrás se van y los demás no se mueven.
- **KPI:** puntos que se corren al caminar sin que cambie el camino: todos (minimapa) → 0. Lo mide la escena comparando dos cuadros.
- **Modelos:**
  - PP: un punto marca un lugar del suelo; si se mueve, deja de serlo.
  - 2O: al cambiar de camino los puntos sí se reacomodan, y eso es bueno: dice que hay camino nuevo.
  - Inv: que el primer punto quede lejos de ti. Se dibuja un trocito de ti al primero.

### 3. Que se lean sobre cualquier terreno  ·  chico

- **Solución:** cada punto con un contorno oscuro fino (como la línea), un poco más grande (de 6 a 7 px) y el paso que crece con el zoom del mapa del juego sin pasar de 14 px.
- **KPI:** contraste del punto contra nieve, arena y pasto: sin medir → 3:1 o más (WCAG 1.4.11) en las fotos del punto 1.
- **Modelos:**
  - MT: el verde sobre pasto o el blanco sobre nieve se pierden; se mide en las fotos.
  - Inv: un contorno demasiado grueso ensucia el mapa. Se prueba en la hoja de opciones.

### 4. Hacia dónde y en qué vas  ·  mediano

- **Solución:**
  - A pie, puntos. En vuelo, barco, zepelín o tranvía, raya larga del color de su viaje, como ya promete la ayuda.
  - Cada tantos puntos, una flechita (chevron) que dice hacia dónde sigue.
  - Mientras la flecha busca camino, la ruta se ve rayada y tenue, no solo tenue.
- **KPI:**
  - Tramos que se distinguen sin leer la leyenda: 1 (todo puntos verdes) → 2 (a pie y viaje).
  - Ruta con dirección visible: no → sí.
- **Modelos:**
  - PP: lo que necesitas del punteado es dónde está el camino, hacia dónde va y si es a pie.
  - 2O: más formas son más texturas. Se reusan dos y el tope de 700 por continente no cambia.

### 5. Que no tape nada  ·  chico

- **Solución:**
  - Hueco alrededor de tu flecha en el minimapa (unos 9 px) y alrededor del aro de la meta en los dos mapas.
  - «Tu camino de hoy» más tenue y en hueco (solo el aro), para que no parezca la ruta.
- **KPI:** puntos debajo de tu flecha o del aro: unos 3 → 0.
- **Modelos:**
  - Inv: que la ruta tape justo lo que miras (tu flecha y la meta).

### 6. «Chispas»  ·  chico

- **H:** la opción existe en el menú pero dibuja una línea.
- **Solución (con tu visto bueno):** quitarla del menú. Quien la tenga guardada ve la línea, que es lo que ya veía.
- **KPI:** opciones del estilo que hacen lo que dicen: 2 de 3 → 2 de 2.
- **Modelos:**
  - PP: una opción que no hace nada confunde.
  - CC: alto.

**La hoja de opciones:** antes de tocar el addon te enseño tu punteado de hoy al lado de dos o tres propuestas, en las fotos del punto 1.

---

## Frente 2. De un objeto a sus misiones (punto 3)

**H de todo el frente:**

- Los datos ya saben qué misión da cada objeto: fijo (`RewItemId`) o a elegir (`RewChoiceItemId`) (`tools/datos.py:327-330`; `AlfaDatos.FuentesDe(item).mision/.elegir`, `DatosPropios.lua:3462-3473`).
- También saben la cadena de previas, como la arma el servidor (`datos.py:249-291`). `D.Faltan(qid)` la ordena y la deja con la misión al final (`src/Alfa_Rutas/Disponible.lua:363-423`).
- `AlfaRuta.Desbloquear(qid)` ya arma y sigue el plan «Llegar a X» con esa cadena (`Previas.lua:102-141`).
- La ficha del objeto enseña «Recompensa de misión» y la etiqueta «Serie de misiones», pero no la cadena (`Origen.lua:162`, `Fichas.lua:232-239`). La ficha de la misión solo enseña las previas directas.
- «Guíame» en una recompensa te lleva con quien da **la última** misión, no a la primera que te falta. Además, la fuente se marca «disponible» aunque falten previas (`Lk.QuestBlock`, `Alfa_Enciclopedia/Datos.lua:631-642`).
- Lo de Forever: un objeto que no está en los datos no tiene ficha (`Datos.lua:215-228`). Lo que Alfa aprende de las misiones de Forever (`Alfa_Nucleo/Aprende.lua:364-389`) no guarda sus recompensas.

### 7. «Cómo conseguirlo» con la cadena  ·  mediano

- **Solución:** en la ficha del objeto, un bloque **«Cómo conseguirlo»**:
  - Las misiones en orden, desde la primera que te falta hasta la que te lo da, cada una con su nivel, su zona y cómo vas (hecha, en tu registro, te falta, o te falta nivel).
  - Si hay varias misiones que lo dan, la de cadena más corta para ti va primero.
  - Un botón: **Seguir esta cadena** (`AlfaRuta.Desbloquear`). El recuadro y la flecha la siguen y, al terminar, vuelves a lo de antes.
- **KPI:** para saber qué misiones hacer y en qué orden: abrir la ficha, abrir la misión, ver solo sus previas directas y repetir con cada una → una vista con la cadena completa y un clic para seguirla.
- **Modelos:**
  - PP: tú no quieres la misión, quieres el objeto; la misión es el camino.
  - 2O: también sirve en «Planes»: una meta de objeto que sale de misión usa la misma cadena (`Maneras.lua:707`).
  - Inv: una cadena con una misión de raza, clase o del otro bando que nunca podrás hacer. `D.Faltan` ya la cierra: se dice «no la puedes hacer: es de …», sin botón.
  - CC: alto en lo clásico (datos de VMaNGOS); bajo en Forever (frente 2, punto 9).

### 8. «Guíame» y «disponible», al derecho  ·  chico

- **Solución:** «Guíame» en una recompensa lleva a la primera misión que te falta. Una fuente con previas pendientes dice «te faltan N antes».
- **KPI:** fuentes marcadas «disponible» con previas pendientes: las que haya → 0 (prueba con la cadena de Arathi 651 → 652 → 653 de `prueba_171_previas.lua`).

### 9. Lo de Forever, aprendido del juego  ·  mediano

- **H:** no sé qué misiones dan el saco de dormir, y no lo voy a inventar ni sacar de una página web (`docs/LEGAL.md`).
- **Solución:** Alfa aprende de lo que el juego te enseña, como ya hace con las misiones de Forever:
  - Al abrir la ventana de una misión, sus recompensas (fijas y a elegir). Lo da el juego al verla.
  - Al recibir un objeto como recompensa, qué misión te lo dio.
  - Lo aprendido se comparte con tu manada (la Red de siempre, `1g`) y pasa al paquete de todos con `tools/aprende.py`.
  - Un objeto de Forever que Alfa vio entra al buscador con su nombre del juego.
- **KPI:**
  - Objetos de Forever que se pueden buscar: 0 → los que Alfa vio.
  - Misiones de Forever con recompensas: 0 → las que viste.
- **Modelos:**
  - MT: los datos clásicos no cubren Forever. El territorio se aprende jugando.
  - 2O: el saco de dormir sale en el buscador solo cuando alguien de la manada vio su misión. Si nadie la ha visto, la ficha lo dice («aún no sé de dónde sale») con lo que sí sabe: que da Descanso reforzado.
  - Inv: aprender algo mal (una recompensa de otra misión). Solo se anota lo que el juego dice de esa misión.

---

## Frente 3. Misiones por lo que te dan (punto 4)

**H:**

- `N.Equipo` ya sabe si un objeto es para tu clase y si mejora lo que traes (`Alfa_Builds/Puntaje.lua:12-39`, rama en `:491-516`).
- `Alfa_Builds/Floja.lua` busca tu pieza más floja y de dónde sale, también de misiones (solo las que ya puedes tomar, hasta tu nivel +3).
- No existe una lista de «misiones que te dan algo bueno». La Enciclopedia tiene los filtros (`origen = mision`, `usable`, `nivel`), pero ninguna búsqueda guardada los usa (`Busquedas.lua:31-33`).

### 10. «Te dan algo para ti»  ·  mediano

- **Solución:** una lista de misiones a tu alcance (tu nivel +3, cadenas incluidas) cuya recompensa te sirve:
  - una pieza que mejora la que traes (con cuánto, para tu rama);
  - una bolsa más grande que la más chica que traes;
  - un arma de un tipo que sabes usar.
  - Cada una con su zona, nivel, tiempo y cuántas misiones antes.
- **KPI:** misiones con una mejora para ti que Alfa te dice antes de tomarlas: 0 → todas las de tu alcance.
- **Modelos:**
  - PP: lo que importa es la recompensa para **tu** personaje, no la mejor en general.
  - 2O: esta lista es una de las pestañas del lanzador (frente 4), no una página más.
  - Inv: juzgar mal una pieza porque el juego no la ha cargado. Se juzga con el catálogo (`E.DeRegistro`) sin esperar, y se dice «≈» si es aproximado.
  - CC: medio: los pesos de cada rama son de Alfa, no verdades.

---

## Frente 4. Recomendaciones que cambian tu seguimiento (punto 5)

**H:**

- Ya hay varias cosas que recomiendan algo:
  - las casillas de Inicio («¿Qué quieres hacer?»);
  - la ventana del Asistente;
  - las ideas de Planes;
  - «Misiones para ti» en «Llévame a…»;
  - la línea de sugerencia del recuadro.
- Ninguna dice a la vez la zona, el nivel, el bando, el tiempo, lo que ganas y el peligro. Las ideas de Planes solo lo enseñan al pasar el ratón.
- En la revisión de la 1.5.9 ya eran 10 maneras de armar un plan (`docs/notas-1.5.9/retro-menu.md:109-110`).
- Lo que usas (tu juego, desde el 11/12):
  - Mis misiones 79 veces, Planes 37, Inicio 28.
  - En Inicio nunca tocaste «Empezar». En Planes nunca tocaste «Seguir» ni «Armar mi plan».
  - Lo que sí tocas son los renglones de Mis misiones.
  - Cerraste el recuadro 9 veces y lo abriste 1.
- Datos que hay:
  - zona, nivel de la zona, nivel de la misión, quién la da y dónde;
  - recompensas (XP, dinero, objetos, reputación);
  - previas, peligro (`AlfaRuta.Riesgo`) y si es de grupo (por su enemigo).
- Datos que faltan:
  - bando de la zona: solo 17 zonas tienen dueño, más las 3 de Forever (`AD.BandoZona`, `DatosPropios.lua:3328-3342`);
  - un campo de «élite» en la misión;
  - el tiempo por camino real de muchas a la vez (es caro: `N.Viaje.Estimar`).

### 11. Una lista para decidir  ·  grande

- **Solución:** un lanzador con renglones claros. Cada renglón lleva:
  - qué es (misión, cadena, mazmorra, oro u oficio);
  - zona y su nivel, con el color de tu nivel;
  - de quién es la zona: tuya, del otro bando o disputada, y si hay pueblo neutral;
  - a cuánto está (a unos N min);
  - lo que ganas: XP, oro u objeto, con «mejora» si te sirve;
  - el peligro: élite, de grupo, nivel alto o tierra ajena.
- Encima, cinco filtros:
  - **Subir de nivel**
  - **Objetos para ti** (frente 3)
  - **Cadenas**
  - **Mazmorras**
  - **Oro**
- **KPI:** datos que ves de cada recomendación antes de decidir: 1-2 (nivel y zona, a veces solo al pasar el ratón) → 6.
- **Modelos:**
  - PP: decidir si vas pide saber cuánto cuesta (tiempo, peligro) y cuánto rinde (XP, oro, objeto).
  - 2O: si el renglón trae todo, Planes e Inicio pueden apuntar aquí en vez de repetir sus propias ideas.
  - Inv: que sea la manera número 11 de armar un plan y confunda más. Por eso el punto 14.
  - CC: alto en los datos clásicos; medio en el tiempo de viaje (se calcula en línea recta y se afina el de las primeras 5).

### 12. Elegir = cambiar tu seguimiento  ·  chico

- **Solución:** un solo botón **Ir** por renglón, con lo que ya existe:
  - misión en tu registro → `AlfaRuta.LlevameMision`;
  - misión que aún no tomas o una cadena → `AlfaRuta.Desbloquear`;
  - oro o una zona → `AlfaRuta.Hacer`;
  - plan → `Pl.Seguir`.
  - El recuadro y la flecha cambian juntos; al terminar vuelves a lo de antes.
- **KPI:** clics de «quiero eso» a que el recuadro y la flecha lo sigan: 3 (abrir Planes, ideas, clic) → 2 (abrir, Ir).
- **Modelos:**
  - Inv: con el recuadro cerrado (como juegas) solo cambia la flecha, y no lo notas. Al elegir se abre el recuadro una vez, o la flecha dice a dónde va.

### 13. De quién es cada zona  ·  chico

- **Solución:** la tabla de zonas de Alfa marca las de cada bando, las disputadas y los pueblos neutrales (Gadgetzan, Bahía del Botín, Vista Eterna, Trinquete), con lo que ya trae `tools/viajes.py` (pueblos neutrales `N`).
- **KPI:** zonas con su bando conocido: 17 + 3 → todas las de nivel 1-60.
- **Modelos:**
  - MT: el juego solo te dice el bando de la zona donde estás. Lo demás sale de la tabla de Alfa, revisada contra lo que dice el juego al entrar a cada zona (`Z.Dueno`).

### 14. Menos es más: dónde va y qué reemplaza  ·  chico (decisión tuya)

- **Opciones:**
  - (a) Una pestaña **«Para ti»** dentro de Misiones, junto a Mis misiones, Mazmorras y Enciclopedia. Es donde más estás (79 visitas).
  - (b) Una sección nueva en el menú, como dibujaste: ocho nombres.
  - (c) Dentro de Planes, en lugar de las ideas de hoy.
- **Lo que absorbería, en cualquier opción:**
  - «Misiones para ti» de «Llévame a…»;
  - las ideas de Planes;
  - la casilla «Cerca» de Inicio, que lleva al lanzador.
  - Nada se quita sin tu visto bueno.
- **Mi recomendación:** (a). Está donde ya juegas, no agrega un nombre al menú y deja a Planes para tus metas largas.

---

## Frente 5. Lo apuntado de la 1.8.0 (punto 6)

### 15. La flecha de 7 segundos  ·  chico

- **H:** con la 1.8.0 la flecha halló 3 caminos en 2,3 s de promedio y 7 s el peor. Esa cuenta va desde que pide el camino hasta que lo tiene, e incluye las esperas por los datos del mapa a pie, por una pelea o tras una pantalla de carga (`motor/Alfa/Viaje/Seguir.lua:1012`, `:1055`).
- **I:** el peor fue el primer camino al entrar, mientras cargaban los datos del continente.
- **Solución:**
  - Primero, la medida por partes: esperando datos, esperando pelea, buscando.
  - Luego se ataca la parte que pese. Si es la carga, los datos de tu continente se piden en cuanto entras, fuera de pelea y en pedazos.
- **KPI:** peor búsqueda de verdad (sin esperas): sin medir → medir; meta: 2 s o menos.
- **Modelos:**
  - MT: no arreglar lo que no se ha medido.
  - Inv: cargar antes pesa en memoria desde el inicio. Se mide contra el punto 16.

### 16. La memoria en una sesión larga  ·  (lo juegas tú)

- **H:**
  - Con la 1.7.8: de 55 a 76 MB en 1 h 23 min.
  - Con la 1.8.0: de 42 a 67 MB en 8 min (sesión corta).
- **Solución:** juegas una hora y `tools/leer_juego.py` compara. Se ataca lo que crezca de más, y nada más.
- **KPI:** memoria más alta en una hora: 76 MB (1.7.8) → menos.

### 17. El minimapa por zona  ·  mediano

- **H:** las misiones con varios dadores pierden alguno en el minimapa (pendiente de la 1.8.0, punto 17).
- **Solución:** los datos traen cada misión en todas las zonas de sus PNJ.
- **KPI:** dadores de una misión que salen en el minimapa: el primero → todos.

---

## Frente 6. Lya (punto 7)

### 18. Bostezo y rascarse  ·  chico

- **Solución:** dos poses nuevas con `tools/lya_hd.py --juego`, el mismo estilo B de la 1.8.0. Te las enseño antes, en una hoja.
  - Bostezo: cuando llevas un rato quieto.
  - Rascarse: de vez en cuando, en reposo.
- **KPI:** poses: 14 → 16. Texturas: 8 MiB → las mismas, si caben en las hojas de hoy.
- **Modelos:**
  - Inv: que se vea demasiado seguido y canse. Cada una sale como mucho una vez cada 10 min.

---

## Lo que no entra (y por qué)

- Sacar datos de Forever de páginas web (Wowhead u otras): regla de `docs/LEGAL.md`. Lo de Forever se aprende del juego.
- Recomendaciones que salgan solas como aviso: el lanzador se abre cuando tú quieres. El recuadro sigue con una sola sugerencia.
- Mandar recomendaciones al chat del grupo: nada sale solo al chat de otros.

---

## La prueba MAPA

### M · Mis hechos

- Juegas con Puntos, y el banco nunca los ha dibujado.
- Los puntos del minimapa se reparten desde tu lugar: se corren al caminar.
- La ayuda promete líneas en vuelo y el código pone puntos.
- «Chispas» no existe.
- Los datos clásicos ya unen objeto → misión → cadena, y `AlfaRuta.Desbloquear` ya la sigue. Falta enseñarla en la ficha del objeto.
- El saco de dormir (211527) es de Forever y no está en ningún dato de Alfa.
- Lo que más usas es el renglón de Mis misiones. Nunca tocaste «Empezar» de Inicio ni «Seguir» de Planes.
- Juegas con el recuadro cerrado.

### A · Admito lo que no sé

- Qué misión o PNJ da el saco de dormir.
- Cómo se ven tus puntos en tu pantalla: lo sabré con las fotos del punto 1, y tú me dices si se parece.
- Si los 7 s de la flecha fueron la carga de los datos (punto 15).
- De qué bando es cada zona en Forever, fuera de las 17 de siempre y las 3 suyas: se revisa contra el juego.
- Si te sirve más un lanzador dentro de Misiones o una sección propia en el menú.

### P · Pido que me cuestiones

Las preguntas de abajo.

### A · Aporto contexto

- La regla «menos es más» (07/12): pocas cosas nuevas, cada una con su prueba, y el menú sencillo.
- «Un solo recuadro, nada flotando» (10/12).
- Los datos de Forever solo salen del juego, nunca de una web.

## Para decidir contigo

1. ¿Dónde va el lanzador? Pestaña «Para ti» en Misiones (mi recomendación), sección nueva en el menú o dentro de Planes.
2. ¿Qué te molesta del punteado de hoy?
3. El saco de dormir: ¿sabes qué misión o PNJ lo da, o que Alfa lo aprenda al verlo?
4. ¿Qué debe recomendar primero el lanzador?

## Decidido contigo (17/12)

1. **El lanzador** va como pestaña **«Para ti»** dentro de Misiones, junto a Mis misiones, Mazmorras y Enciclopedia. El menú se queda con siete nombres.
2. **El punteado:** lo que molesta es que **a veces salen varios caminos donde debe ir uno**, sobre todo **al llegar de un viaje** en barco, grifo o zepelín. A veces se pierde en el terreno o se mueve al caminar, «pero no está mal, se tiene que adaptar»: resolviendo lo primero queda más que suficiente.
   - Entra un punto nuevo, **«Un solo camino»** (1b, abajo), y va primero.
   - Los puntos 1 (las fotos) y 5 (no tapar la meta ni tu flecha) se quedan, porque ayudan a ver el arreglo.
   - Los puntos 2 (que no se muevan), 3 (contorno), 4 (flechitas y raya en vuelo) y 6 («Chispas») **no entran**: menos es más.
3. **El saco de dormir:** que Alfa lo aprenda del juego (punto 9) y lo comparta con la manada.
4. **El orden del lanzador:** Subir de nivel, Objetos para ti, Cadenas que llevan a algo, Mazmorras y oro.

### 1b. Un solo camino  ·  mediano  ·  va primero

- **H (lo que dices):** a veces salen varios caminos por donde debe ir uno, y pasa al llegar de un viaje en barco, grifo o zepelín.
- **I (de dónde puede salir, por revisar en el banco):**
  - Dos dibujos de la misma ruta en el mismo mapa: la capa de Alfa en el mapa del juego y la línea del mapa del juego (`LineaJuego.lua`), y uno se queda atrás.
  - La forma gruesa del camino (por las puertas) y el camino fino juntos un momento.
  - El tramo de antes del viaje que no se borra al llegar.
  - «Tu camino de hoy» que anota el vuelo o el barco como si lo hubieras caminado y se ve como otra ruta.
  - Un barco entre continentes cuyo muelle de llegada se dibuja sobre el continente de salida (`Trayecto.lua:413-414`).
- **Solución:** primero la escena que lo repite (caminar, tomar un grifo o un barco, llegar) y cuenta los caminos dibujados en cada mapa; luego se arregla lo que la escena diga.
- **KPI:** caminos dibujados al llegar de un viaje: los que salgan en la escena → 1 por mapa.
- **Modelos:**
  - MT: no lo he visto; lo dices tú y el banco nunca lo dibujó con puntos.
  - Inv: arreglar la causa equivocada. Por eso la escena falla primero con el código de hoy.

### Regla de la 1.8.1: nada repetido (pedido tuyo, 17/12)

«Que no se repita data ni se duplique información en varias pestañas, porque eso haría que no sea del todo responsivo.»

- **Una sola cuenta:** las recomendaciones se calculan una vez, en el fondo (`N.Tarea`, cediendo al cuadro), y todos los lugares leen esa misma lista: la pestaña «Para ti», «Misiones para ti» de «Llévame a…» y la casilla de Inicio. Ninguno vuelve a calcularla.
- **Sin renglones repetidos:** «Para ti» solo trae lo que **no** está en Mis misiones (lo que aún no tomas, cadenas, mazmorras, oro). Una misión de tu registro vive en Mis misiones y nada más.
- **Una sola cadena:** la cadena de un objeto (Enciclopedia) y la de una recomendación salen de la misma función (`D.Faltan`), con su memoria de siempre.
- **Lo que se reemplaza, no se suma:** «Misiones para ti» y las ideas de Planes pasan a leer o abrir «Para ti» en vez de tener su propia lista (con tu visto bueno al verlo).
- **KPI:**
  - Cálculos de recomendaciones al abrir tres lugares: 3 → 1.
  - Misiones que salen a la vez en Mis misiones y en «Para ti»: 0.
  - Tiempo de cuadro al abrir «Para ti»: 25 ms o menos (la vara de `prueba_172_paginas`).
