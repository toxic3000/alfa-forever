# 1.5.8 — Equipo 3: el seguidor (lo que el jugador ve: flecha, línea, minimapa, rastreador)

Build en `dist158-seguidor`. Dueño de `motor/Alfa/Viaje/Seguir.lua`, `Viaje.lua`, `Velocidad.lua`, `Seguidor.lua`
(nuevo), `motor/Alfa/Nav/Arrow.lua`, `src/Alfa_Mundo/Trayecto.lua`, `LineaJuego.lua`, `Rastro.lua`; toque fino en el
rumbo de `src/Alfa_Rutas/Rastreador.lua`.

## Contrato (seguidor → todos)

**Una sola verdad:** la flecha sigue UN camino por caminata; la línea del mapa de Alfa, la del mapa del juego, la del
minimapa, el rastreador y Hoy dibujan y dicen **solo eso**. Nadie más pide un camino a pie para dibujarlo (ni
`V.Camino`, ni `V.Sendero`, ni nada del buscador): leen esto.

### `V.CaminoFlecha() -> g | nil`  (alias: `V.Geometria()`, el nombre que pidió el banco)
Lo que sigue la flecha en la caminata de ahora (el tramo a pie `S.ci` del viaje, o la caminata sola al destino).
`nil` si no hay caminata (sin destino, en un vuelo/barco, en el muelle, en otro continente, sin tu posición). Al llegar
se queda la de la caminata.

| Campo | Qué es |
|---|---|
| `g.version` | número; el mismo que `V.CaminoVersion()` cuando se publicó esta tabla |
| `g.c` | continente (el `c` de `UnitPosition`/`N.Viaje`) |
| `g.pts` | `{ x1, y1, x2, y2, ... }` en yardas del mundo (norte, oeste), del primer punto al fin de la caminata. **Nunca se modifica**: cada versión es una tabla nueva (copiarla no hace falta) |
| `g.fuente` | `"senderos"` (camino fino) · `"forma"` (la forma de la ruta del buscador mientras llega lo fino) · `"red"` (la red de los bots: solo si mide ≤ 1,6 veces la recta) · `"recta"` (buscando, sin camino, al elevador, objetivo de zona o con «Caminar por caminos de verdad» apagado) |
| `g.estado` | `"listo"` · `"forma"` · `"buscando"` (el buscador busca: la flecha dice «buscando el camino…») · `"espera"` (recta mientras llega el paquete del mapa a pie o sales de la pelea) · `"sinCamino"` (fallo honesto: recta y se reintenta) · `"apagado"` (`nav.navRouting = false`) · `"elevador"` · `"area"` |
| `g.tx, g.ty` | el fin de la caminata (el fin del tramo, o el destino) |
| `g.sigue` | **vivo** (cada muestra de la flecha): el número de punto (1, 2, 3... = `pts[2k-1], pts[2k]`) con el que sigue la línea **desde ti**. Lo ya caminado queda antes. La línea es: tu marca → `sigue` → … → el final |
| `g.miraX, g.miraY` | **vivo**: el punto exacto al que apunta la flecha ahora |
| `g.yardas` | **vivo**: lo que dice la flecha: lo menos de «derecho a un punto del camino de adelante (tu proyección o uno de sus puntos a ≤ 150 yd) + lo que queda de él desde ahí». Cambia a lo más lo que caminas: nunca salta ni sube mientras te acercas |
| `g.fuera` | **vivo**: yardas de ti al camino (tu proyección); para `/alfa viaje` y el banco |

### `V.CaminoVersion() -> n`
Sube **cada vez que cambia la polilínea** que sigue la flecha: un camino nuevo, la forma → el camino fino, un fallo →
recta, otra caminata (otro tramo, otro destino), se acaba la caminata. **No** sube porque avances sobre el mismo camino
(`sigue`, `mira` y `yardas` cambian solos). Empieza en 1.

### Mensaje `ALFA_VIAJE_CAMINO (version)`
`B.Emitir`/`N.Escuchar`, cada vez que sube la versión (en el mismo cuadro). Quien dibuja lo oye y redibuja: el mapa de
Alfa (`Trayecto.lua`, `cambio()`), el del juego y el minimapa (`LineaJuego.lua`, `Lj.Redibujar()`). `ALFA_VIAJE_RUTA`
sigue igual (los tramos del viaje).

### `V.Trazos()` (lo que dibujan el mapa y el minimapa)
- El tramo de ahora, si es a pie: **los puntos de `V.CaminoFlecha()`** (`puntos = { c, pts... }`) con `flecha`
  (su versión), `sigue` y `buscando = true` mientras la flecha va en recta buscando (se dibuja tenue, alfa 0,45).
- Los tramos de después: lo que el buscador ya sabe **sin buscar** (`V.PedirCamino(..., { leer = true })`; con el
  buscador de la 1.5.7, `V.Sendero(..., { leer = true })`), si no la recta. **Nunca la red de los bots**.
- `Trayecto.lua` (`avanzar`) y `LineaJuego.lua` (`Tr.Avance`) toman `g.sigue` para la caminata de la flecha: la línea
  sale de ti hacia el punto que dice la flecha. Sin tope que corte: con puntos solo se ponen los que caen en la vista;
  con línea, si el camino tiene más puntos que pedazos libres, se toma uno de cada n (y siempre el último).

### El rumbo (rastreador y Hoy)
`V.UltimaMuestra()` → sus valores 5.º y 6.º (norte, oeste) son **de ti hacia donde apunta la flecha** (la mira), no hacia
el destino. El rastreador y Hoy ya los leen para decir «al sur», «al oeste»: dicen lo que la flecha.

### Cómo usa el seguidor al buscador (contrato de `buscador.md`)
Todo en un solo lugar de `Seguir.lua` (`caminoNuevo`/`caminoViejo`, `vistaRecta`, `leerCamino`):
1. Una caminata nueva (otro fin de tramo u otro destino): `r = V.PedirCamino(c, x, y, tx, ty, { z2, urgente, alCambiar })`
   **una vez**; cada muestra lee `r.version`. Sube → se toma `r.pts` (`forma` o `listo`) como camino nuevo y el
   seguidor **te alcanza** sobre él (ventana: lo que caminaste desde `r.desde` + 60 yd). `buscando` → recta. `fallo` →
   recta («sinCamino»), o la red si `r.pts` viene (y mide ≤ 1,6 × la recta).
2. Se vuelve a llamar `V.PedirCamino` desde tu lugar **solo** si el seguidor lo pide (a más de 25 yd del camino y sin
   vista recta; con la forma o la red, a 160 yd), cada 1 s como mucho y nunca mientras `r.rehaciendo`; o tras un fallo,
   pasado `r.reintento` y 25 yd (cada fallo seguido dobla los yd y la espera, hasta 8 veces).
3. Rehacer el plan con la misma caminata (mismo destino y fin de tramo) **conserva** `r` y el camino.
4. Vista: `V.VistaRecta(c, x1, y1, x2, y2)` cada 0,5 s como mucho (≤ 6 preguntas, de 150 yd adelante hacia atrás).
Sin `V.PedirCamino` (el buscador de la 1.5.7), lo mismo con `V.Camino`: una pregunta en vuelo se sigue mirando **desde
donde se pidió** (así no se tira), y si el buscador viejo contesta con «tu lugar + el camino de antes» (`desde()`), se
le quita ese primer tramo de regreso.

### Lo que hace el seguidor (`motor/Alfa/Viaje/Seguidor.lua`, propio, desde la descripción de `analisis-anterior.md` §4-5)
`Sg.Nuevo(pts) -> st`, `Sg.Alcanzar(st, x, y, hasta)`, `Sg.Paso(st, x, y, vista, ahora) -> miraX, miraY, yardas, fuera,
pedir`, `Sg.PuntoEn(st, u)`:
- proyección sobre el camino con histéresis (ventana de 60 yd adelante; el tramo que sigue al que pasaste gana con estar
  igual de cerca, uno más allá con 4 yd menos), **nunca hacia atrás** (lo caminado no vuelve);
- mira deslizante a ≤ 35 yd de ti y ≤ 45 yd adelante dentro de un pasillo de 20 yd; se para en las esquinas de verdad
  (> 60° medido sobre 15 yd de cada lado: la escalera de celdas no cuenta) hasta que estás a 10 yd; a un lado del camino
  la mira se aleja contigo (1,45 × lo que te separa: unos 45° hacia adelante);
- fuera del camino (> 35 yd): adelante de tu proyección en diagonal (tanto como lo que te separa, de 10 a 60 yd);
- vista recta en campo abierto (10-100 yd del camino): el punto más lejano adelante (≤ 150 yd) al que se va derecho;
  mientras se ve no se pide otro camino; se sostiene 12 yd;
- pide otro camino a las 25 yd (sin vista); un camino que llega tarde te alcanza (el tramo más adelantado a ≤ 6 yd del
  más cercano, en lo caminado + 60 yd).

## Qué hice (y qué causa raíz resuelve)

| Causa (plan / análisis) | Arreglo | Dónde |
|---|---|---|
| Plan 1 / envivo C1 / caso C1: la línea se quedaba con el primer camino (la misma tabla `S.bufCa`) | Cada camino es una tabla nueva con versión; `ALFA_VIAJE_CAMINO`; `Trayecto` firma con `V.CaminoVersion()` y lo oye; `LineaJuego` lo oye | `Seguir.lua` (`publicar`), `Trayecto.lua` (`firmaRuta`, oyente), `LineaJuego.lua` |
| envivo C6 / caso C2: mientras busca, la línea dibujaba la red de los bots | `V.Trazos` dibuja lo que sigue la flecha (la recta tenue mientras busca); los tramos de después solo lo ya sabido, nunca la red | `Seguir.lua` (`V.Trazos`, `leerCamino`) |
| envivo: la línea con puntos se cortaba a 700 | Solo los puntos en la vista; con línea, uno de cada n | `Trayecto.lua` (`trazar`) |
| Plan 4 / envivo C3 / anterior §4: el seguidor por índice apuntaba atrás (47-50 de 120 a 30-40 yd) | Seguidor nuevo por proyección, mira, vista, nunca atrás | `Seguidor.lua`, `Seguir.lua` (`porCamino`) |
| anterior causa 2 / caminos C6: re-preguntar cerca de la salida te regresaba a ella (`desde()`) | Alcanzar elige el tramo más adelantado; con el buscador viejo se quita el tramo de regreso | `Seguidor.lua` (`Alcanzar`), `Seguir.lua` (`caminoViejo`) |
| anterior causa 1 / envivo C4: la búsqueda se tiraba al moverte 66 yd | La pregunta en vuelo se mira desde donde se pidió; con `V.PedirCamino`, una por destino | `Seguir.lua` |
| Plan 3: al llegar tarde el camino no te alcanzaba | `Sg.Alcanzar` con lo caminado + 60 yd | `Seguidor.lua` |
| caminos C6 caso `corredor`: rehacer el plan tiraba el camino (dos búsquedas de 11 s) | `avisar()` ya no tira el camino; `porCamino` lo suelta solo si es otra caminata; el rodeo solo con el primer camino fino del destino | `Seguir.lua` |
| Plan «fallo honesto» / decisión 3: la red de los bots guiaba la flecha (29 982 yd) | La red solo si ≤ 1,6 × la recta; si no, recta «sin camino a pie» y reintento a los 15 s y 25 yd (dobla en cada fallo) | `Seguir.lua` |
| envivo «rumbo»: el rastreador decía «al sur» con la flecha al oeste | `V.UltimaMuestra` 5.º y 6.º = hacia la mira | `Seguir.lua` (`S.haciaN/O`) |
| envivo C3 / R3: la distancia subía aunque te acercaras | `yardas` ya no depende de la mira | `Seguidor.lua` |
| Plan «mientras busca»: «buscando camino» | El renglón del tiempo: «≈ 10 min a pie · buscando el camino…» / «· sin camino a pie» | `Arrow.lua` (`avisoCamino`), `Viaje/Textos.lua` + 7 idiomas |
| caso C6 / pedido del coordinador: «Pueblo enemigo: Gadgetzan» | Un maestro de vuelo de la otra facción con uno de la tuya (o neutral) a ≤ 400 yd no es pueblo enemigo; los dos (Datos.lua `P.PuebloEnemigo` del equipo 4 y lo propio) tienen que decir «enemigo» | `Seguir.lua` (`esEnemigo`) |

Sin migración (la 15 queda libre).

## Antes y después (banco, 60 cuadros/s, reloj fiel, `BANCO_FIEL=1`, el jugador camina)

`tools/banco/prueba_158_seguidor.lua` (mía). «Aislado» = lo de los equipos 1, 2 y 4 como en HEAD (para medir solo el
seguidor); «árbol» = con el buscador nuevo del equipo 2 a medio hacer (02/12 noche).

| Caso | 1.5.7 (HEAD) | 1.5.8 aislado | 1.5.8 árbol |
|---|---|---|---|
| Junto al camino, Baldíos 15/30/40 yd: hacia atrás (≥ 100°) | 0 / 238 de 449 (p90 154°) / mucho | 0 / 0 / 0 (p90 37° / 55° / 48°) | 0 / 0 / 0 (p90 47° / 62° / 58°) |
| Desvío de 56 yd en Elwynn y volver a la flecha | te regresa 64 yd por el camino; no llega | corrige a los 0,7 s, 0 regresos, llega | corrige a los 0,2 s, llega |
| Desvío de 50 yd en Los Baldíos | — | corrige a los 0,0 s | corrige a los 0,1 s |
| /reload en el Marjal (la captura de Toxic): línea = flecha | 24 s de 50 con otra línea (la red, 29 982 yd) | 0 vistazos con otra línea; la flecha nunca la red | 0; primer camino a los 9,7-10 s (antes 34,5) |
| El rumbo del rastreador = el de la flecha | no («al sur» con la flecha al oeste) | sí («4228 yd al sureste») | sí |
| Rehacer el plan con la misma caminata | camino tirado, otra búsqueda | mismo camino, 0 búsquedas | igual |
| «Pueblo enemigo: Gadgetzan» | sí | no | no |

La prueba **falla con HEAD** en sus 4 pasos (`python -I tools/falla_antes.py prueba_158_seguidor.lua`).

## Lo que no se pudo / quedó a medias

- **La forma de la ruta** (`r.estado == "forma"`) ya la sigo y la dibujo, pero no la vi en el banco: el buscador nuevo
  todavía no la daba cuando probé. La flecha al «primer paso obligado» mientras busca sale de ahí: sin la forma, recta.
- Con el buscador nuevo a medio hacer: Elwynn y los Reinos del Este no siempre tenían su paquete (el equipo 1 lo
  estaba rehaciendo), y en una corrida el primer camino junto al camino tardó 10 s: es del buscador.
- **Velocidad.lua, Viaje.lua, Rastro.lua**: no hizo falta tocarlos.
- `/alfa viaje` (Comando.lua, equipo 4) podría decir «Línea = flecha (camino N, fuente, estado)» con `V.CaminoFlecha()`.

## Para el coordinador

- **`tools/prueba.py` con el árbol entero (02/12 noche, `dist158-seguidor`):** fallan sobre todo las de navegación por
  el trabajo a medio hacer de los equipos 1 y 2 (los paquetes de Kalimdor rehaciéndose: «no cargó
  Alfa_Senderos_Kalimdor», `sinDatos`, LEGAL sin licencias en `Alfa_Senderos_Kalimdor_*`; `prueba_150/151/152/155_senderos`,
  `157_navegacion`, `158_buscador/cima/montado/barco/caso_toxic/senderos`, y mi propia `158_seguidor` sin el mapa a pie
  de Kalimdor). Con lo de los equipos 1, 2 y 4 como en HEAD (mi carpeta aislada) pasan `149_eta`, `149_viaje`,
  `151_navegacion`, `155_detalles`, `155_viajes`, `156_mapa`, `156_calidad`, `157_navegacion`, `157_integracion`,
  `rutas` y la mía. Otras que no son mías: `143_nucleo` (Alfa_Mundo guarda 662-668 KB, techo 600: lo mismo con mis
  `Trayecto.lua`/`LineaJuego.lua` de HEAD; es lo nuevo de bordes, `CostaDatos.lua`), `145_ux` y `156_ruido` (las notas
  de la 1.5.8 en `Novedades.lua`/«Lo nuevo»).
- **Las pruebas viejas que sustituyen `V.Sendero`** (`prueba_155_seguir.lua` entera, partes de `150_senderos`) no sirven
  con el buscador nuevo: con `V.PedirCamino` el seguidor ya no llama a `V.Sendero` para la flecha. Hay que pasarlas a
  `V.PedirCamino` falso (o a `CAMINANTE`).
- **Pruebas viejas que cambian por diseño:** `prueba_155_seguir.lua` paso 2 espera que con «lejos» la flecha tome la red
  de antes (Villadorada → Abadía: la red mide 1,6013 × la recta, justo arriba del tope de la 1.5.8) y 3-5 búsquedas en
  490 yd (ahora 2: cada fallo dobla). Con la regla de la red ≤ 1,6 (decisión 3) eso ya no pasa: hay que ajustar la prueba
  (otra meta, o esperar «sinCamino»).
- `prueba_155_senderos.lua` paso 7 (peso del paquete Kalimdor) falló solo en mi carpeta aislada (restauro los paquetes de
  HEAD): no es mío.
- El equipo 4 tocó `Seguir.lua` (`puebloEnemigo`, `not n.neutral`); lo conservé dentro de `esEnemigo`.
- `src/Alfa_Mundo/Textos.lua:471` (equipo 6, bordes) tenía una cadena sin cerrar en una corrida (`unfinished string`).

## Para el banco (equipo 7)

- `V.Geometria()` existe (alias de `V.CaminoFlecha()`), con `pts`, `fuente`, `version` (y lo demás de arriba).
- `prueba_158_desvio` a): «la distancia subió 20-28 yd» viene del caminante: en el modo `ruta` con `lado`, en cada esquina
  de la ruta se pone de golpe al otro lado del giro (`Poner`, salta 2·lado·sen(θ/2): 15-30 yd en un cuadro). Lo que
  salta alejándose del destino sube cualquier distancia honesta. En mi prueba, descontando lo que el caminante salta
  alejándose (la recta al destino), la flecha sube 0 yd. Sugerencia: descontarlo, o que el caminante doble las
  esquinas en arco.
- `prueba_158_desvio` b) 50 yd dio 3,5 s en una corrida y pasó en otra (depende de cuándo llega el camino rehecho del
  buscador, reloj de verdad). Desde entonces la mira vuelve al camino a ~45° hacia adelante (antes 10 yd adelante, ~80°).

## Qué revisar en el juego (Toxic)

1. Marjal Revolcafango 65,5 66,6 → Dirge (Gadgetzan), `/reload`: mientras busca, la flecha derecho con «· buscando el
   camino…» y la línea del mapa recta y tenue (nunca la vuelta por Desolace); cuando llega el camino, la flecha y la
   línea (mapa de Alfa, mapa del juego y minimapa) cambian **a la vez**. Ningún «Pueblo enemigo: Gadgetzan».
2. Camina 30-40 yd al lado del camino (por la pradera): la flecha nunca te apunta hacia atrás; la distancia baja.
3. Sal 50 yd de lado y vuelve a seguir la flecha: en 1-2 s te lleva en diagonal hacia adelante, nunca de regreso.
4. El rastreador dice el rumbo de la flecha («al sureste» si la flecha va al sureste), no el del destino.
5. Con puntos (`nav.lineStyle = dots`) y un viaje largo, la línea llega hasta el final en el mapa de Alfa.

## CHANGELOG

- ES: «La línea del mapa, la del minimapa y el rastreador dicen siempre lo mismo que la flecha: cuando la flecha halla
  otro camino, la línea cambia en ese momento (antes se quedaba con el primero y daba vueltas que nada que ver).»
- ES: «Caminar junto al camino o salirte de él ya no hace que la flecha apunte hacia atrás: te devuelve en diagonal
  hacia adelante en uno o dos segundos.»
- ES: «Mientras busca el camino, la flecha va derecho y lo dice (“buscando el camino…”); ya no sigue rutas de 30 000 yd.»
- ES: «Gadgetzan, Bahía del Botín y los demás pueblos con maestros de vuelo de los dos bandos ya no salen como «Pueblo
  enemigo».»
- EN: "The map line, the minimap line and the tracker now always match the arrow: when the arrow finds a new path, the
  line changes at the same moment (before, it kept the first one and went way off)."
- EN: "Walking beside the path or stepping off it no longer makes the arrow point backwards: it brings you back
  diagonally forward in a second or two."
- EN: "While it looks for the path, the arrow points straight and says so ("finding the way…"); no more 30,000-yard
  detours."
- EN: "Gadgetzan, Booty Bay and other towns with flight masters for both factions no longer show up as “Hostile town”."
