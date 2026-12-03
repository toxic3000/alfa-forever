# 1.5.8 — Análisis «anterior»: la navegación de la 1.4.6 (Polestar_Nav) contra la de hoy

Solo análisis. No se tocó `src/`, `motor/` ni `tools/`. Scripts de medición en `docs/notas-1.5.8/anterior/`
(corren el código **real** de los dos lados en Lua 5.1 con lupa; nada se copia a Alfa).

## Resumen

1. **El mapa a pie de hoy (Senderos) no es lo que falla**: en 10 tramos medidos los caminos de hoy miden lo mismo o menos
   que los de la 1.4.6 (7 de 9 dentro de ±6 %; uno 14 % más corto; uno que hoy no sale: «lejos»). Lo que se perdió es
   **la dinámica**: cómo se pide el camino, qué se hace mientras llega, cómo se
   sigue y qué pasa cuando falla.
2. El «caminabas 1 o 2 s y ¡pum!» de la 1.4.6 eran cuatro piezas juntas: una búsqueda en vuelo **nunca se reiniciaba por
   moverte** y al llegar te alcanzaba donde ibas (`Follow.Catch`); re-preguntas baratas (búsqueda jerárquica con lo de la
   meta guardado: ~1 s); un seguidor que miraba 35–45 yd adelante y nunca hacia atrás; y, si no había camino, flecha
   **derecha** con reintento a los 15 s / 25 yd.
3. Hoy: una búsqueda larga se **tira** si te alejas 66 yd de donde empezó (a caballo y 30 fps, Thelsamar→Menethil **nunca**
   llega en 40 s: 5 búsquedas, 2 terminadas y tiradas) y cada re-pregunta lejos es otra búsqueda entera (3,5–10 s contra
   ~1–2 s); una re-pregunta a ≤ 66 yd **reusa el camino viejo y te regresa a su salida**; un fallo manda la flecha por la
   **red de bots** con memoria de 120–180 s.
4. Lo que hay que **reimplementar** (con código propio, sobre Senderos): búsqueda jerárquica por pedazos (HPA*), «una
   búsqueda por meta» + alcanzar al jugador, seguidor con pasillo/vista/histéresis, seguimiento del piso, alisado que
   cruce pisos con reglas de costo y agua, caminos horneados para los pasos de las guías, y fallo honesto.
5. Licencias: ideas y algoritmos sí (HPA*, jalar la cuerda, seguir por proyección: conocimiento público); código de
   Polestar/SPF no (regla de Toxic, `parecido.py`); **los mapas de Leffe no se pueden usar de ninguna forma** (permiso
   personal al autor de Polestar, sin licencia pública).

---

## Cómo se midió (y por qué sirve como «la 1.4.6»)

- La 1.4.6 armaba Polestar 0.3.7.2 renombrado (`git show v1.4.6:tools/build.py`, `tools/alfa.json` → `upstream:
  0.3.7.2`) y sus parches (`git show v1.4.6:tools/parches.py`) **no tocan** `Routing/`, `Walk.lua` ni `Follow.lua` (solo
  el `.toc` de Alfa_Nav, `Nav.lua`, `Travel.lua`, `Transit.lua`, `Journey.lua`). Correr `upstream/polestar-0.3.7.2/
  Polestar_Nav` tal cual **es** correr la navegación de la 1.4.6; no hizo falta armar un worktree.
- `anterior/comparar.py`: el buscador de la 1.4.6 (`Path.FindSync` con sus mapas `Polestar_Nav_EK`) y Senderos de hoy
  (`AlfaViaje.Sendero`, como `tools/senderos.py lua`) en los mismos tramos (PNJ de VMaNGOS). Los ms son CPU de Lua 5.1
  sin JIT (el intérprete del juego): sirven para comparar entre los dos, no son los del juego.
- `anterior/reinicio.py`: Senderos **cuadro por cuadro** (su tope real de nodos y ms por cuadro, reloj de CPU de verdad),
  con el jugador caminando y la flecha re-preguntando cada 2 s como `Seguir.lua`.
- `anterior/reuso.py`: te sales ~50 yd del camino cerca de donde se pidió: qué contesta Senderos.
- `anterior/seguidores.py`: el mismo camino de Senderos seguido por el núcleo de `porCamino` (hoy, portado a Python) y
  por `Follow.Step` de la 1.4.6 (corrido en Lua).
- `anterior/capas.py`, `anterior/zigzag*.py`, `anterior/agua.py`: cuánto alisa cada uno y si el alisado cruza agua.

Reproducir: `.venv/Scripts/python -I docs/notas-1.5.8/anterior/<script>.py` (necesita `upstream/` en disco).

---

## 1. Cómo funcionaba la 1.4.6

### 1.1 Los datos (`Polestar_Nav`, `Polestar_Nav_EK`, `Polestar_Nav_Kalimdor`)

| Qué | Detalle | Dónde |
|---|---|---|
| Origen | «Leffe's navigation maps» (formato 5) **condensados** por la herramienta de Polestar (`forge nav pack --leffe`), hechos del cliente de Forever 1.60.1.70532. Polestar solo añadía nombres de área y los «chokepoints». Antes (formato 2) era la rejilla propia de Polestar, crecida del formato de Shortest Path Forever. | `Polestar_Nav/CREDITS.md:86-93`, `PACK.json` |
| Rejilla | Cada pedazo ADT (533 yd) = un **clúster** de 128×128 celdas de **4,17 yd** (SPF usaba 8 yd). Cada celda: su superficie base + **pisos** encima/abajo (túnel bajo montaña, ciudad bajo ruinas, las dos puntas de un elevador). | `Routing/PathGrid.lua:10-20`, `Nav/Nav0.lua:1-50` |
| Por nodo | `kind` (bloqueado / se camina / agua) + **clase de suelo** (normal, camino, pendiente suave, empinada, interior, ciudad interior) + bits de **pueblo de la Alianza / de la Horda**; altura; pasos abiertos (+x, +y, diagonales); enlaces entre pisos; **arcos de un solo sentido** (saltos y caídas); zona (uiMapID por trozo de 16×16) y **área WMO** por nodo (la subzona de ese piso). | `PathGrid.lua:257-293`, `Nav0.lua:7-50` |
| Grafo abstracto | **Entradas** en los bordes de cada clúster y **aristas precalculadas** entre entradas: costo para Alianza, Horda y sin facción, más yardas. Reinos del Este: 526 clústeres con datos, **91 778 entradas, 614 209 aristas**; Kalimdor 118 898 / 760 818. | `PACK.json`, `PathGrid.lua:1146-1178` |
| Extras | `hubs` (pueblos con discos x, y, r) para avisar «pueblo hostil»; `Chokepoints.lua` (352 en el Este: elevadores, puertas, puentes, túneles, bocas de cueva y edificio, pasos) para partir la caminata en pasos. | `Nav0.lua:66+`, `Nav/Chokepoints.lua` |
| Tamaño | ~17 MB (Este) y ~21 MB (Kalimdor) de cadenas zlib en Lua, cargadas a pedido por continente (nunca en combate); al leer, cada clúster se descomprime en 5-6 cadenas de bytes (0,2-0,45 MB), con techo de 8 MB de clústeres y 16 MB de grafo. | `Polestar_Nav/API.lua:16-28`, `PathGrid.lua:137-160` |

### 1.2 El algoritmo

- **HPA*** (búsqueda jerárquica): (1) Dijkstra dentro del clúster de la salida hasta sus entradas y dentro del de la
  llegada desde sus entradas (hacia atrás); (2) A* sobre el grafo de entradas con las aristas ya calculadas; (3) se
  **refina** con A* dentro de cada clúster por el que pasa; (4) se **jala la cuerda** (`smooth`): se queda con los giros
  y desde cada ancla salta al punto más lejano «a la vista». `Routing/PathGrid.lua:10-12`, `Path.lua:1006-1470`.
- **Costo** por paso = largo × multiplicador de la clase del nodo al que entras (estilo «balanced»: camino 0,8,
  pendiente suave 1,3, empinada 2,5, interior 2,0) × 3 en agua × 20 en un pueblo de la otra facción × 3 o 20 en zonas
  muy arriba de tu nivel. `Routing/Costs.lua:20-36`, `Path.lua:18-21`, `Nav/Walk.lua:163-188`.
- **Heurística admisible**: yardas octiles × el multiplicador más chico (0,8): nunca sobreestima, el camino es el
  mejor del grafo. `Path.lua:79-85`. (Hoy: W = 1,2 o 1,0 sobre un costo mínimo de 0,8, ver §2.)
- **Atajos**: misma celda-clúster → A* directo con cota; caminata corta entre clústeres (≤ 400 yd en recta) → el árbol
  de la salida solo hasta la cota que hace falta (`BOUNDED_YARDS`, para «las re-preguntas de la flecha alrededor de un
  objetivo»). `Path.lua:784-787, 1033-1130`.
- **Cachés que hacían baratas las re-preguntas**: el árbol de la **llegada** (la meta no se mueve) se guarda
  (`connect`, `ENDTREES = 4`, `endsMax = 256` conexiones); los clústeres decodificados se quedan 60 s; las tablas de la
  búsqueda 15 s. `Path.lua:578-630`, `PathJobs.lua:89-115`.
- **Boceto** (`FindCoarse`): solo el grafo de entradas, sin rejilla: la forma del camino al instante para dibujar en el
  mapa mientras llega el fino. `Path.lua:1473-1483`.
- **Muchos a uno** (`FindMany`, Dijkstra abstracto): el planificador medía de una vez las caminatas reales desde los
  lugares cercanos al destino (vuelos, muelles, portales, posada; hasta 16 a ≤ 3000 yd). `Path.lua:1623-1848`,
  `Walk.lua:1156-1364`.
- **Elevadores**: cada par de plataformas es un vértice abstracto con costo fijo 175 (≈ 25 s). `Path.lua:771-782`.
- **Caídas y saltos de un sentido** (arcos de Leffe): la búsqueda baja por un risco que no se puede subir.
  `PathGrid.lua:596-640`.

### 1.3 Cómo partía el trabajo entre cuadros

- Corutinas con **3 ms por cuadro sin importar los fps** (`Path.budget = 3`); se cede cada 64 expansiones si pasó el
  plazo. `PathGrid.lua:25, 79-105`.
- Cola con prioridades: primero las respuestas, luego la caminata **de la flecha** (`urgent`: se lleva todo el
  presupuesto), luego lo que el jugador ve, al final las medidas. `PathJobs.lua:18-82`; la flecha marca su búsqueda
  `urgent` en `Walk.lua:919-924`.
- Nada en combate (se pide al salir). `PathJobs.lua:122`, `Walk.lua:857`.

### 1.4 Cada cuánto recalculaba y por qué

| Qué | Cuándo | Dónde |
|---|---|---|
| Muestra de la flecha | 20 por segundo (0,05 s); el giro se suaviza en el rumbo del mapa (12/s, tope 3,5 rad/s) y tu orientación se quita en cada cuadro | `Polestar/Nav/Arrow.lua:50-52, 612-630` |
| Seguidor (`Follow.Step`) | en cada muestra, sin crear tablas | `Walk.lua:1040`, `Follow.lua:276` |
| Tu piso | cada 0,25 s si te moviste ≥ 1 yd | `Walk.lua:421-430` |
| **Re-pregunta** | solo si estás a **> 25 yd** del camino **y** no ves un punto del camino adelante (campo abierto) **y no hay otra búsqueda en vuelo**, a lo más cada 2 s (cada 10 s si faltan > 2000 yd) | `Walk.lua:201-205, 1063-1073` |
| Destino nuevo | si se movió > 1 yd: cancela y pregunta ya | `Walk.lua:997-1007` |
| Sin camino | reintenta pasados 15 s **y** 25 yd | `Walk.lua:206, 1013-1015` |
| Piso hallado tras preguntar sin altura | una re-pregunta (≤ 5 s) | `Walk.lua:444, 1008-1011` |
| Plan de viaje | por eventos (destino, zona, aterrizaje, piedra, temporizador de misión); 30 s y 50 yd; al llegar las medidas, solo cambia si va por otro lado | `Travel.lua:12-14, 101` |

### 1.5 Qué seguía la flecha (`Polestar/Nav/Follow.lua`)

- **Proyección** sobre el camino (no «llegar al punto»): el tramo más cercano dentro de 60 yd adelante; uno más lejano
  solo gana si está **4 yd** más cerca (histéresis: las dos patas de una horquilla no se pelean). `Follow.lua:276-320`.
- **Mira deslizante**: el punto más lejano del camino a ≤ **35 yd** de ti y ≤ **45 yd** adelante, mientras el camino quede
  dentro de un **pasillo de 20 yd** de la línea hacia él (los zigzags de un camino no lo mueven); en una **esquina de
  verdad** (> 60°) se para en la esquina cortando ≤ 10 yd. Tramos cortos (≤ 8 yd) se suavizan 1-2-1.
  `Follow.lua:127-146, 338-452`.
- **Juntarte al camino**: el primer giro a ≤ 50 yd del inicio, afuera, no cuenta (te incorporas en diagonal). `Follow.lua:56-63`.
- **Vista en campo abierto**: a 15–100 yd del camino, la mira es el punto más lejano hasta 150 yd adelante al que
  `Path.Sight` dice que puedes ir en línea recta (sin muro, risco, agua, interior ni pueblo hostil); mientras lo ves,
  **no se re-pregunta**. Se sostiene 12 yd sin verlo. `Follow.lua:64-97, 342-372`, `PathGrid.lua:1550-1637`.
- **Te saliste más allá de 35 yd**: apunta al camino **10 yd adelante** de tu proyección, nunca a un punto de atrás.
  `Follow.lua:454-460`.
- **Camino que llega tarde** (`Follow.Catch`): se buscó desde donde estabas hace unos segundos; al llegar, la proyección
  empieza en **tu lugar sobre él** (a ≤ 25 yd y hasta lo caminado + 60 yd adelante), no en su inicio. `Follow.lua:34-41,
  155-188`, `Walk.lua:1032-1040`.
- **Bloqueos**: no avanza más allá de un cambio de piso (> 6 yd y > 45°), ni del último punto antes de un chokepoint
  (`stop`) hasta que llegas a 5 yd. `Follow.lua:13-31`.

### 1.6 Agua, barcos, vuelos, portales, elevadores, ciudades con pisos, salirse del camino

- **Agua**: × 3 por yarda a nado (`swim = 3`); un fantasma camina sobre el agua (× 1). Al alisar, una recta **solo cruza
  agua donde el camino ya nadaba** y nunca por suelo más caro que lo más caro de ese tramo. `Nav0.lua:64`,
  `PathGrid.lua:1639-1708`.
- **Barcos, zepelines, tranvía, portales a pie, piedra, teleportes, vuelos**: el planificador (`Travel.lua`) con Dijkstra
  sobre esos lugares; caminatas en recta × 1,25 **y luego medidas de verdad** por el buscador hacia el destino
  (`Walk.Measure`) y re-planeadas si cambia la ruta. Muelles con punto de abordaje **sobre la cubierta** (altura para el
  buscador). Constantes: llegar 12 yd, abordar 60, alejarte 90, llegada 120. `Travel.lua:1-56, 78-95`.
- **Elevadores**: en el grafo (175) y la caminata se parte en el elevador. `Path.lua:771-782`, `Walk.lua:116-122`.
- **Ciudades con pisos**: Forever no da tu altura (`UnitPosition` z = 0), así que Walk.lua **sigue tu piso** por
  continuidad: lee las superficies de tu celda cada 0,25 s, sigue la más cercana a tu piso anterior (sube ≤ 4 yd, baja
  lo que sea); al no saberlo usa «adentro/afuera» y **el nombre de la subzona** del juego contra el área WMO de cada
  piso; en Entrañas sigue varios candidatos hasta que queda uno. Busca desde ese piso. `Walk.lua:51-120, 421-830`.
- **Salirse del camino**: ver §1.5 (vista, 10 yd adelante, re-pregunta a 25 yd sin búsqueda en vuelo, Catch).

### 1.7 Por qué «caminabas 1 o 2 segundos y ¡pum!»

Cifras de `anterior/comparar.py` (CPU de Lua; a 3 ms por cuadro):

| Momento | Qué hacía la flecha | Cuánto tardaba |
|---|---|---|
| Destino nuevo, primera búsqueda | Derecho al destino (`Walk.lua:1019`: sin camino aún) y el boceto en el mapa | frío: 12–667 ms → 4–222 cuadros → **0,1–3,7 s a 60 fps** |
| Llega el camino | `Catch` te pone sobre él donde vas: «¡pum!», cambia de dirección | — |
| Te sales > 25 yd (sin vista) | Sigue el camino viejo apuntando 10 yd adelante de tu proyección | re-pregunta: 46–325 ms → **~0,3–1,1 s a 60 fps** (Thelsamar→Menethil: 181 ms ≈ 1 s) |
| No hay camino | Derecho; reintenta a los 15 s y 25 yd | — |

Eso es exactamente lo que Toxic recuerda: a veces apuntaba «mal» (derecho, o al camino viejo) y en 1–2 s llegaba el
bueno. La búsqueda no se reiniciaba por avanzar, así que **siempre** llegaba.

---

## 2. Pieza por pieza contra hoy

| Pieza | 1.4.6 | Hoy | Veredicto |
|---|---|---|---|
| Mapa a pie | 4,17 yd, pisos, clases de suelo, arcos de un sentido, área por nodo; de Leffe (sin licencia para nosotros) | 8,33 yd, hasta 8 capas por celda, 4 costos (suelo, agua baja, a nado, camino), zonas unidas; **propio**, del juego instalado, ~5 MB por continente | Hoy **bien**: datos propios y legales; mismos largos (abajo). Faltan caídas de un sentido, pendiente e interior. |
| Largo del camino (10 tramos) | 489 / 621 / 1160 / 758 / 1863 / 1857 / 2932 / (5771) / 5076 / 542 yd | 497 / 623 / 1131 / 721 / 1606 / 1752 / **«lejos»** / 3336 / 4859 / 523 yd | 7 de 9 dentro de ±6 %; Colina del Centinela hoy 14 % más corto (la 1.4.6 prefería caminos y evitaba pendientes); Forjaz→Thelsamar la 1.4.6 sin alturas se va por otro lado. Hoy **falla** Villadorada→Lakeshire (120 001 nodos, «lejos»). |
| Búsqueda | HPA* admisible + cachés de la meta | A* plano con prisa W = 1,2 (1,0 en > 1200 yd) sobre costo mínimo 0,8 (no admisible), tope 120 000 nodos, luego «corredor» de la red de bots (`Senderos.lua:56-60, 868-907`) | Corto: **hoy mejor** (188–653 nodos en ciudad contra 3–35 mil). Largo: **hoy peor** (78–120 mil nodos cada vez; la 1.4.6 re-pregunta con 8–70 mil). |
| Reparto por cuadro | 3 ms, la de la flecha con todo el cuadro | ≤ 3 ms **y** ≤ 400 nodos, compartido con todo Alfa (`N.Tarea`, mínimo 1 ms) (`Senderos.lua:62-66`, `paso` `:1278-1306`) | Parecido en ritmo (hoy ~400 nodos por cuadro; la 1.4.6 ~375–1100 expansiones según si los pedazos ya estaban decodificados); hoy además depende de lo que gaste el resto de Alfa. |
| **Búsqueda en vuelo** | Nunca se reemplaza por moverte (`Walk.lua:1073`: `token == nil`); al llegar, `Catch` | Si te alejas > 8 celdas (66 yd) de donde empezó, la siguiente pregunta (cada 2 s) **empieza otra** y la de antes queda «dejada»; una terminada desde > 66 yd **no se usa** (`Senderos.lua:1341-1344, 1371`) | **Hoy peor. Causa raíz 1.** |
| Re-pregunta tras salirte | Busca **desde ti** (lo de la meta ya calculado) | A ≤ 66 yd de la salida vieja y ≤ 120 s: devuelve el camino viejo con tu lugar delante (`desde`, `Senderos.lua:1349-1358`) y la flecha va **a la salida vieja** (`Seguir.lua:734`, `ca.i = 3`) | **Hoy peor. Causa raíz 2.** |
| Sin camino | Flecha derecha; reintento 15 s y 25 yd | **Red de bots** (mediana 1,49×, p90 3,17× la recta, análisis 1.5.5) para cualquier fallo (`Senderos.lua:1480-1499`); «lejos»/«sinCamino» no se vuelven a buscar desde cerca en 120/180 s (`:792`); reintentos al moverte 60 yd ×2ⁿ (`Seguir.lua:613-690`) | **Hoy peor. Causa raíz 3** («vueltas que nada que ver»). |
| Seguidor | Proyección + histéresis, mira deslizante 35/45 yd en pasillo de 20, vista en campo abierto, 10 yd adelante al salirte, Catch | Apunta **al punto i** (avanza a 8–20 yd o si «lo vas pasando»), fuera a > 45 yd → punto más cercano del camino viejo (puede estar atrás) (`Seguir.lua:508-560, 743-770`) | **Hoy peor**: mismo camino, caminando encima, la mira salta > 30° 3–5 veces por caminata (1.4.6: 0–1). Causa raíz 4. |
| Alisado | Jala la cuerda en todos los pisos, con regla de costo y de agua | Solo en capa 0 (`Senderos.lua:1178`) y solo celdas «abiertas»; no mira agua ni costo salvo «camino» | **Hoy peor**: en Ventormenta 46 de 50 celdas van en capas de arriba y salen 50 puntos (nada alisado); afuera 75 → 64. Causa raíz 5. |
| Tu piso | Seguido por continuidad + subzona | Sin altura (`Velocidad.lua:153-161` da nil: Forever da z = 0) → `IsIndoors()` y, si no se une, «otro piso» (`Senderos.lua:1003-1016`) | **Hoy peor**: adivina en cada pregunta. Causa raíz 6. |
| Guías | **Caminos horneados** por paso (`Baked.lua`, `Legs.lua` ~0,65 MB por raza): flecha con camino al instante, cero búsqueda | Ninguno (las guías miden caminatas fuera del juego solo para el tiempo: `tools/guias_caminos.py`) | Perdido. Mecanismo M7. |
| Planificador | Mide caminatas reales al destino (`FindMany`) y re-planea | Recta × 1,25; una vez por destino `P.Rodeo` si el camino > 1,6× (`Seguir.lua:568-592`) | Hoy peor en elegir vuelo vs caminar. |
| Pasos de la caminata | Chokepoints (puerta, puente, túnel, cueva); la flecha no corta antes de la boca de la cueva | Solo elevadores y pueblos enemigos | Perdido (menor). |
| Elevadores, muelles, vuelos | Como arriba | Mismas constantes y reglas portadas (12/60/90/120, piedra 3 min / 2 min) | **Igual de bien.** |
| Giro de la flecha | Rumbo del mapa suavizado 12/s, tope 3,5 rad/s, 20 muestras/s | Igual (`Arrow.lua:62-68`), muestras 0,05–0,25 s según el caso | **Igual de bien.** |

### Lo que se perdió al cambiar (en corto)

1. Que la búsqueda **siempre llegue** (no reiniciarla por moverte) y alcanzar al jugador al llegar.
2. Re-preguntas **baratas** sin importar el largo (jerarquía + lo de la meta guardado).
3. Fallo **honesto** (derecho + reintento corto) en vez de una red burda.
4. Un seguidor que mira lejos, ignora zigzags, ve en campo abierto y nunca apunta atrás.
5. Saber **en qué piso vas**.
6. Alisar en ciudades y no cortar por agua o suelo caro.
7. Caminos horneados para las guías; caminatas medidas para el plan; pasos en puertas/cuevas; caídas de un sentido.

### Lo que hoy hace mejor

- Datos **propios** del juego instalado, sin permisos de terceros, ~5 MB por continente (contra ~38 MB).
- «Sin camino» al instante entre zonas que no se unen (`mismaZona`).
- Caminatas cortas mucho más baratas (cientos de nodos).
- Un solo presupuesto de fondo para todo Alfa; franjas a pedido; nada en combate.

---

## 3. Causas raíz (desde lo que hacía la 1.4.6), por cuánto pesan en lo que ve Toxic

### 1. La búsqueda larga se tira al moverte → «ahorita ni eso»

`Senderos.lua:1341-1344` (`parecida`: misma meta y salida a ≤ 8 celdas), `:1371` (si no es parecida, otra búsqueda) y
`paso` `:1278` (la vieja ve `busqueda ~= b` y se deja). `Seguir.lua:715-718` pregunta cada 2 s mientras no hay camino.

`anterior/reinicio.py` (jugador en línea recta hacia la meta, como con la flecha derecha):

| Tramo (nodos de una búsqueda) | Velocidad | 60 fps | 30 fps |
|---|---|---|---|
| Thelsamar→Menethil (104 459) | parado / 7 yd/s | camino a los 5,0 s | 10,3 s |
| | 11,2 yd/s (montura) | 4,9 s | **nunca en 40 s**: 5 búsquedas empezadas, 2 terminadas con camino **y tiradas**, 188 009 nodos |
| Forjaz→Thelsamar (78 386) | parado / 7 yd/s | 3,5 s | 6,9 s |
| | 11,2 yd/s | 3,4 s | 19,9 s: 3 búsquedas (2 tiradas), 234 320 nodos |

(La simulación pregunta cada 2 s y al terminar cada búsqueda, como `alTerminar`.) Y eso con el presupuesto entero: en el
juego `N.Tarea` lo reparte con el resto de Alfa. Mientras, la flecha apunta derecho (o a la red de bots si alguna búsqueda
dijo «lejos»). La **primera** búsqueda de la 1.4.6 no era más rápida (Thelsamar→Menethil: 667 ms de CPU ≈ 3,7 s a 60
fps, 7,4 s a 30), pero **nunca se reiniciaba** y luego cada re-pregunta costaba 167–181 ms (≈ 1 s a 60 fps, 2 s a 30);
hoy cada re-pregunta desde > 66 yd es otra búsqueda entera de 78–104 mil nodos (3,5–10 s).

Qué ve el jugador: en caminatas largas o a caballo, la flecha derecha a través de montañas «para siempre».
Por qué el banco no lo vio: corre la búsqueda síncrona o un pedazo por `RUN_TIMERS` con el jugador teletransportado;
nunca hay una pregunta nueva desde 66 yd más allá mientras otra sigue en vuelo. Cómo lo vería: `BANCO_FIEL=1` +
`RELOJ_FIEL()` + jugador que se mueve cada cuadro a 11 yd/s + 30 fps + `N.Tarea` con trabajo ajeno, y revisar «una sola
búsqueda por meta» y «camino en ≤ X s» (la escena `analisis158_envivo_caminar.lua` del área envivo ya tiene el marco).

### 2. Re-preguntar cerca de la salida te regresa a ella

`Senderos.lua:1349-1358` (`desde`: tu lugar + la salida vieja + el camino viejo), reuso 120 s (`HECHA_SEG`, `:1340`)
desde ≤ 66 yd. `Seguir.lua:734` apunta al 2.º punto = la salida vieja.

`anterior/reuso.py` (Villadorada→Villanorte): te sales a 54 yd y a 59 yd de la salida → **ninguna búsqueda nueva** (1 en
total) y la flecha te manda **54–59 yd de regreso** a donde se pidió el primer camino. La 1.4.6 nunca reusaba un dibujo de
otra salida: buscaba desde ti (reusando solo costos de la meta).

Qué ve el jugador: «me manda a dar vueltas»: al principio de cada caminata, si te desvías, la flecha te regresa.

### 3. Un fallo se sigue por la red de bots, minutos

`Senderos.lua:1480-1499` (cualquier fallo → `caminoRed`), `:792` (`FALLO_LARGO`: «sinCamino» 180 s a 36 celdas,
«lejos» 120 s a 30 celdas), `Seguir.lua:509` (`FUERA_RED = 160` yd). La red: mediana 1,49×, p90 3,17× la recta
(`docs/notas-1.5.5/analisis-navegacion.md` hallazgo 3). En `comparar.py` Villadorada→Lakeshire da «lejos» tras 120 001
nodos (en el juego pasa al corredor de esa misma red). La 1.4.6 encontraba ese camino con 23 540 expansiones (3 678 en
caliente) y, sin camino, apuntaba derecho.

### 4. El seguidor apunta a nodos y no a una mira deslizante

`Seguir.lua:508-560, 743-770`. `anterior/seguidores.py`, mismo camino de Senderos, jugador encima a 7 yd/s, 20 muestras/s:

| Tramo | Saltos de la mira > 30° — hoy | — 1.4.6 |
|---|---|---|
| SW posada → cocina (497 yd) | 5 | 0 |
| Villadorada → Villanorte (721 yd) | 3 | 0 |
| Villadorada → Colina del Centinela (1606 yd) | 4 | 0 |
| Villadorada → Villa Oscura (1752 yd) | 5 | 1 |

Y fuera del camino: hoy, a > 45 yd, el punto más cercano del camino viejo (`masCercano`, puede estar atrás) hasta que
llega otro; la 1.4.6, 10 yd adelante de tu proyección, y en campo abierto el punto más lejano a la vista (sin re-preguntar).

### 5. No se alisa en ciudades (ni casi afuera)

`Senderos.lua:1161-1195` (`alisar`: solo si `ka == 0`, `:1178`; `derecho` solo capa 0 «abierta»). `anterior/capas.py`:
SW posada→cocina, 46 de 50 celdas en capas de arriba → **50 puntos tras alisar** (todo el camino es la escalera de
centros de celda de 8,33 yd; 49 de 49 tramos < 13 yd, 21 giros ≥ 40°); Villadorada→Villanorte 75 celdas → 64 puntos.
La 1.4.6: 28 y 37 puntos. Con el seguidor de nodos (causa 4) eso es la flecha que «baila» en la ciudad. Además
`derecho` no revisa agua ni costo (`anterior/agua.py`: tramos rectos que cruzan hasta 6 celdas «a nado»; no se pudo
confirmar si la búsqueda nadaba ahí: regla ausente, no bug probado).

### 6. Sin seguimiento del piso

`Velocidad.lua:153-161`: sin z de Forever, cada pregunta adivina el piso con `IsIndoors()` (`Senderos.lua:686-725`) y
rescata con `otroPiso`. La 1.4.6 seguía el piso por continuidad (§1.6). Es la raíz del «piso falso bajo Ventormenta»
(1.5.5, hallazgo 2) y de los caminos que salen por el techo o el subsuelo.

### 7. Lo demás que se perdió (pesa menos)

Caminos horneados de las guías, medir caminatas para el plan, pasos en puertas/cuevas (`stop`), caídas de un sentido,
costo de pendiente e interior, boceto instantáneo en el mapa.

---

## 4. Mecanismos a reimplementar (con nuestros datos)

Todos con código **nuevo de Alfa** sobre Senderos (que sale del juego instalado). Prioridad 1 = arregla lo que ve Toxic.

| # | Mecanismo | Cómo con nuestros datos | Costo | Beneficio | Prio |
|---|---|---|---|---|---|
| M1 | **Una búsqueda por meta** | En `V.Sendero`: si hay una búsqueda en vuelo a la **misma llegada** (celda y piso), contestar «buscando» aunque la salida se haya movido; al terminar, el camino se toma aunque estés lejos de su salida (M2 te pone sobre él). Solo un destino nuevo cancela. | ~40 líneas en `Senderos.lua` | Las largas siempre llegan (hoy «nunca» a caballo/30 fps) | 1 |
| M2 | **Alcanzar al jugador** al llegar un camino | En `Seguir.lua`: buscar tu proyección en el camino nuevo a ≤ 25 yd y hasta lo caminado + 60 yd adelante; empezar ahí (no en el 2.º punto). Quitar `desde()` (nunca anteponer tu lugar a una salida vieja). | ~60 líneas | Sin «regresar a la salida vieja»; el «¡pum!» de la 1.4.6 | 1 |
| M3 | **Fallo honesto** | La flecha nunca sigue la red de bots: derecho + rótulo claro; reintento a los 15 s **y** 25 yd (no 120–180 s); la red solo para dibujar un boceto si acaso. | ~30 líneas (`Senderos.lua:1480-1499`, `Seguir.lua:600-690`) | Adiós «vueltas que nada que ver» por fallos | 1 |
| M4 | **Seguidor por proyección** | Nuevo `motor/Alfa/Viaje/Seguidor.lua` (propio): proyección con ventana 60 yd e histéresis 4 yd; mira deslizante ≤ 35 yd y ≤ 45 yd adelante en pasillo de 20 yd; esquinas > 60°; suavizado de tramos ≤ 8 yd; juntarte al camino; fuera > 35 yd → 10 yd adelante de tu proyección; re-preguntar a > 25 yd. Sin datos nuevos. | 1–2 días + escenas | Flecha estable (0–1 saltos contra 3–5), nunca atrás, menos re-preguntas | 1 |
| M5 | **Búsqueda jerárquica (HPA*)** sobre los pedazos de Senderos | Fuera del juego (`tools/senderos*.py`): por pedazo (64×64 celdas), las **entradas** = tramos de celdas unidas en cada borde (por capa; una o dos por tramo); Dijkstra desde cada entrada dentro del pedazo → aristas entrada-entrada (costo 2 bytes; podar las dominadas). En el juego: Dijkstra de la salida dentro de su pedazo (≤ 4096 × capas), el de la llegada **guardado por meta**, A* admisible sobre entradas, refinar solo los 2–3 pedazos siguientes al instante (el resto a pedido) y dibujar el boceto de entradas en el mapa. Las zonas unidas siguen dando «sin camino» al instante. | Herramienta 2–3 días; datos +1,5–3 MB por continente (estimado por el tamaño del grafo de la 1.4.6 a la mitad de resolución); Lua ~500 líneas | Re-preguntas de 5–15 mil nodos **sin importar el largo** (0,2–0,7 s a 60 fps); sin «lejos», sin corredor de bots; boceto instantáneo; mide «muchos a uno» para el plan (M9) | 1–2 |
| M6 | **Seguir tu piso** | Nuevo `Viaje/Piso.lua`: cada 0,25 s si te moviste ≥ 1 yd, las capas de tu celda (`Se.AlturaDe`, `capasDe`), quedarte con la más cercana al piso de antes (sube ≤ 4 yd, baja lo que sea); 30 yd de salto o pantalla de carga → desconocido; sembrar con `IsIndoors()` y, mejor, con el **área WMO por capa** (número del juego: `senderos_modelos.py` ya lee los grupos WMO; guardar su id de área por nodo) contra `GetSubZoneText`. Pasar ese z a `V.Sendero` como `z1`. | Lua 1 día; datos +1 campo por nodo de capa > 0 (pequeño) | Fin del «piso falso» de raíz (Ventormenta, Entrañas, Forjaz) | 2 |
| M7 | **Caminos horneados** para cada paso de guía | `tools/guias.py` ya mide con Senderos (`guias_caminos.py`): guardar la polilínea alisada de cada paso en `Alfa_Guias_*` (formato propio: deltas en varint) y que `Seguir.lua` la tome si el paso coincide y estás a ≤ 25 yd (como `takeBaked`, `Walk.lua:946-988`). | ~0,5–1 MB por parte de facción; 1–2 días | La guía (el uso principal) con camino **al instante** y sin búsqueda en el juego | 2 |
| M8 | **Alisar en todos los pisos con reglas** | Reescribir `derecho/alisar`: seguir la superficie (capa) de celda en celda con `Se.Vecinos`, no solo capa 0; una recta solo cruza «a nado» donde el camino ya nadaba y nunca por un costo mayor que el más caro de ese tramo (ni pueblo enemigo); quitar el requisito de celda «abierta» para pasos interiores bien unidos. | ~1 día | Ciudades con 25–30 puntos en vez de 50; flecha y línea del mapa limpias | 2 |
| M9 | **Medir caminatas para el plan** | Con M5: «muchos a uno» desde el destino sobre el grafo de entradas para los vuelos/muelles/portales a ≤ 3000 yd; re-planear solo si cambia la ruta. | ~1 día tras M5 | Mejor vuelo contra caminar; sustituye `P.Rodeo` | 3 |
| M10 | **Vista en campo abierto** | `Se.Vista(x1,y1,z1,x2,y2)` sobre celdas (la de M8) y en el seguidor: a 15–100 yd del camino, apuntar al punto más lejano a la vista (≤ 150 yd adelante); sostenerlo 12 yd; no re-preguntar mientras lo ves. | ~0,5 día tras M4/M8 | Menos re-preguntas; corta campo abierto como un jugador | 3 |
| M11 | **Pasos y caídas** | Fuera del juego: bocas de cueva/edificio (capa de objeto ↔ terreno), puentes y túneles (celdas de capa > 0 que unen dos zonas), y **caídas de un sentido** (bajar > `ESCALON` sin rebasar una altura segura) como lados de una vía en `senderos_suelo.py`. | 2–3 días | Pasos «Entra a la cueva»; no rodeos donde se baja de un salto | 3 |
| M12 | **Costo de pendiente e interior** | Con alturas por celda: bit de «empinada» (× 2,5) e «interior» (× 2) al empacar. | ~0,5 día + re-empacar | Caminos más naturales (por el camino, no por la ladera) | 3 |

No recomendado ahora: **malla de polígonos** (navmesh tipo Recast + embudo). Daría rectas óptimas con menos nodos, pero
es reconstruir toda la herramienta y el formato; M5 + M8 dan casi lo mismo sobre lo que ya hay. Tampoco «landmarks»
(ALT): ~16 distancias por celda serían decenas de MB.

---

## 5. Propuesta de rediseño (desde lo de antes)

**Fase A — la dinámica (M1–M4), sin datos nuevos.** Lo que más pesa y lo más barato.
- `motor/Alfa/Viaje/Senderos.lua`: «una búsqueda por meta» (M1); quitar `desde()` y el reuso por salida cercana; fallos
  con 15 s / 25 yd y sin red (M3).
- `motor/Alfa/Viaje/Seguir.lua` → nuevo `Viaje/Seguidor.lua` (M2 + M4): `porCamino` le pasa el camino y tu lugar.
- Pruebas que deben **fallar con el código de hoy**: (a) «a 11 yd/s y 30 fps, Thelsamar→Menethil da camino en ≤ 12 s y
  con una sola búsqueda» (hoy: nunca, 5 búsquedas); (b) «te sales 55 yd cerca de la salida: la flecha no apunta a la
  salida vieja» (hoy: sí, 54–59 yd); (c) «un fallo no pone `V.FuenteCamino() == "red"` en la flecha»; (d) «caminando
  sobre el camino en Ventormenta la mira no salta > 30°» (hoy 5). Con `BANCO_FIEL=1`, `RELOJ_FIEL()`, el jugador
  moviéndose cada cuadro y `N.Tarea` con trabajo ajeno (el marco de `analisis158_envivo_caminar.lua`).

**Fase B — el buscador (M5, M8, M6).** `tools/senderos_empacar.py` + nuevo `tools/senderos_red.py` (entradas y aristas
por pedazo, en los mismos paquetes `Alfa_Senderos_*`, versión 6); `Senderos.lua` con conectar/abstracto/refinar.
Pruebas: `tools/senderos_revisar.py --comparar` (mismos largos que hoy ±5 %) y una nueva medida de nodos por re-pregunta
(≤ 15 000 en los 400 tramos), más las de la fase A.

**Fase C — contenido (M7, M9–M12).** Caminos horneados en las guías y lo demás.

Cómo se sabe que en el juego sí funciona: `/alfa viaje` debe mostrar por destino **una** búsqueda, su tiempo hasta el
camino y `fuente = senderos` (nunca `red` en la flecha); Toxic camina Ventormenta→cocina y Thelsamar→Menethil a caballo.

---

## 6. Licencias y crédito

| Pieza | Licencia | Qué se puede tomar | Crédito |
|---|---|---|---|
| **Polestar** (addon, `Polestar/`) | GPL-3.0 **solo v3** (`Polestar/LICENSE`), con partes de SPF | Ideas y algoritmos. El código sería compatible con la GPL-3.0 de Alfa, pero **no se copia** por regla de Toxic (1.4.5: ninguna atadura; 1.5.0: `tools/parecido.py --revisar` falla con 8+ líneas iguales). | Ya está: `HISTORIA_POLESTAR`. En público, «mejoras del motor de Alfa» (memoria «mejoras-propias-del-motor»). |
| **Polestar_Nav** (`Routing/`, `Walk.lua`, `Follow.lua`…) | GPL-3.0-or-later; `Routing/*.lua` llevan el copyright de **Cillian Berragan** + los de Polestar (`Polestar_Nav/LICENSE`, `CREDITS.md`) | Igual: solo ideas (HPA*, jalar la cuerda, proyección con histéresis, mira en pasillo, Catch). | «Inspirado en Shortest Path Forever, de Cillian Berragan» ya está en Créditos (`motor/Alfa/UI/Options.lua:1088`). Si se reimplementa M4–M5, basta mantenerlo. |
| **Shortest Path Forever** | GPL-3.0-or-later; Cillian dio permiso a Polestar (2026-10-15, issue #143) — permiso a Polestar, no a Alfa | Ideas y algoritmos (no hacen falta permisos). | El «Inspirado en» de arriba; por cortesía, si se hace M5 se puede decir «la idea de buscar por pedazos viene de su trabajo». |
| **Mapas de Leffe** (`Polestar_Nav_EK/Kalimdor`, `Nav*.lua` formato 5, y los `Legs.lua` de las guías, horneados sobre ellos) | **Sin licencia pública**: «used with Leffe's permission given to Polestar's author» (`Polestar_Guides/LICENSE-DATA.txt:118-122`, `CREDITS.md:86-93`) | **Nada**: ni los datos, ni derivados (caminos horneados, entradas, chokepoints). Solo comparar en local, como hoy (`docs/LEGAL.md`, Senderos). | — (no viaja nada suyo). |
| Algoritmos | Conocimiento público: A*, Dijkstra, HPA* (Botea, Müller y Schaeffer, 2004), jalar la cuerda / embudo, seguimiento por proyección («pure pursuit»), histéresis | Todo. | No hace falta. |

Regla práctica para quien implemente: escribir desde **esta descripción** (nombres y estructura de Alfa, en español),
sin tener abiertos los archivos de `upstream/`; al terminar, `tools/parecido.py --revisar` y `tools/legal.py`.

---

## 7. Lo que está bien (no tocar)

- Senderos como **fuente de datos**: propio, legal, del juego, caminos tan largos como los de la 1.4.6; zonas unidas.
- El planificador de viajes portado con las mismas reglas (muelles, vuelos, piedra, portales).
- El giro de la flecha (resorte 12/s, tope 3,5 rad/s) y su muestreo adaptativo.
- El presupuesto único de fondo (`N.Tarea`), las franjas a pedido y «nada en combate».
- Las caminatas cortas: baratas (cientos de nodos).

## 8. Para repartir

| Qué | A quién |
|---|---|
| M1, M3 (una búsqueda por meta, fallo honesto) y quitar `desde()` | navegación (Senderos.lua) |
| M2, M4, M10 (seguidor nuevo, Catch, vista) | navegación (Seguir.lua → Seguidor.lua) |
| M5, M8 (HPA* en herramienta y en el juego; alisado por pisos) | datos/Senderos (tools/senderos*.py) + navegación |
| M6 (piso por continuidad; área WMO por capa) | datos/Senderos + navegación |
| M7 (caminos horneados de las guías) | guías (tools/guias.py, Alfa_Guias) |
| M9, M11, M12 | después de M5 |
| Escenas que fallan hoy (§5 fase A) | banco, sobre el marco de `analisis158_envivo_caminar.lua` |
