# 1.5.8 — Integración (la navegación, de raíz)

Equipo de integración. Árbol completo de los 7 equipos, armado en `dist/` con `python -I tools/build.py`. Metas: las
pruebas de aceptación de la navegación pasan todas juntas, y `python -I tools/prueba.py` en «todo bien» dos veces
seguidas, arreglando cada falla por su causa. Lo de las notas de versión (`Novedades.lua`, `LoNuevo.lua`, CHANGELOG)
es del coordinador: no lo toqué.

## Estado final de las pruebas de aceptación

Todas pasan (0 errores), juntas en el mismo árbol, en las dos últimas corridas de `prueba.py` y en una vuelta suelta al
final (cada una sola, con el reloj fiel). Cifras de esa vuelta suelta:

| Prueba | Tope | Final |
|---|---|---|
| `prueba_158_caso_toxic` (/reload en el Marjal, 60 c/s) | camino ≤ 10 s; nunca > 3 × la recta ni la red; línea y minimapa = flecha ≥ 98 %; atrás ≤ 2 % | camino a los **8,6 s** (8 s esperando el paquete tras el /reload); 4 377 yd; línea y minimapa: igual 23 + recta 17 de 40 parado, 80/80 caminando; 0 hacia atrás; la distancia no sube |
| `prueba_158_montado` (30 c/s) | a) ≤ 12 s, ≤ 2 búsquedas, 0 tiradas; b) ≤ 7 s; c) ≤ 9 s | a) **0,6 s**, 1 búsqueda, 0 tiradas, 4 942 yd; b) **0,7 s**; c) **0,5 s**; línea y minimapa 79-80 de 80 |
| `prueba_158_desvio` (60 c/s) | a) 0 a ≥ 90°, p90 ≤ 65°, sube ≤ 10 yd; b) corrige ≤ 2,5 s; c) nunca al inicio viejo | a) 0 atrás, p90 26° / 41° / 30°, sube **0 yd**; b) corrige a los 0,0-0,1 s, 0 atrás; c) corrige a los 0,0 s, 0 al inicio viejo, lo que falta no sube |
| `prueba_158_cima` (Horda, 30 c/s) | ≤ 12 s; nunca «lejos» ni la red; **≤ 1,15 × el óptimo** | 0,4 s y 0,5 s; 4 186 yd (0,96 × el óptimo) y 7 450 yd (0,97 ×); 0 «lejos» |
| `prueba_158_barco` (60 c/s) | ≤ 10 s; parado ≤ 3 s a > 90°; línea y minimapa = flecha | camino a los **1,8 s** tras el barco; 1,8 s a > 90° parado; línea y minimapa 27 + 3 recta de 30, 60/60 caminando |
| `prueba_158_ciudades` | 317 PNJ con camino, nunca el suelo escondido ni la montaña ni las ruinas | 0 sin camino, 0 al piso equivocado en Ventormenta, Forjaz y Entrañas (adentro y afuera); Toxic a la Cocina por las calles |
| `prueba_158_buscador` | ≤ 7 s, peor cuadro ≤ 30 ms, memoria | Theramore → Gadgetzan montado 1,0 s, peor cuadro 4 ms; 0 errores |
| `prueba_158_seguidor` | 0 hacia atrás junto al camino; corrige ≤ 2 s | 0 atrás (p90 26° / 55° / 29°); corrige a los 0,0-0,2 s |
| `prueba_158_senderos`, `_planificador`, `_destinos`, `_bordes`, `_guardado` | las suyas | 0 errores |
| `prueba_158_navegacion` (la de la integración) | plan = flecha; tiempo del plan al buscar; minimapa en el mismo cuadro | «4957 yd (medido)»; 708 s buscando (antes 609, la recta × 1,25); 0 de 6 cambios con el minimapa atrás |

## Cada falla, su causa y lo que hice

### 1. `prueba_158_cima`: un tope imposible (decisión del coordinador)
Pedía el camino ≤ 2 × la recta; el óptimo del mapa a pie de Cima del Trueno a Mojache ya es 2,38 × (lo midieron los
equipos 1 y 2). Medí el óptimo con el A* fino de Python sobre los paquetes de `src/` (`SP.fino_astar`, el de
`tools/senderos_revisar.py --python`): Encrucijada → Cima 4 339 yd (1,59 × la recta), Cima → Mojache 7 676 yd (2,38 ×).
El tope ahora es **1,15 × ese óptimo** (4 990 y 8 827 yd), con comentario «1.5.8». Para Encrucijada → Cima es **más
estricto** que antes (2 × la recta = 5 464). La flecha sigue 4 186 y 7 450 yd (un poco menos que el óptimo de centro a
centro: el camino se alisa). Archivo: `tools/banco/prueba_158_cima.lua`.

### 2. `prueba_158_desvio` a): el caminante saltaba en las esquinas
«La distancia subió 11-28 yd junto al camino» venía del caminante del banco: en el modo `"ruta"` con `lado`, el lado
salía del sentido del tramo de ahora y en cada esquina el jugador se ponía de golpe al otro lado del giro (15-30 yd en
un cuadro), alejándose del destino. Ahora **dobla en arco**: el sentido se promedia en ±1,5·lado (la curva paralela no
hace pico ni en giros de 150°) y el caminante nunca se mueve más de su paso por cuadro. El primer cuadro sigue siendo el
arreglo de la prueba (te pone a un lado; `Medir()` ya no lo cuenta). Con eso: la distancia subió **0 yd** a 15, 30 y 40
yd; p90 26°/30-41°/21-30° (tope 65°). Archivo: `tools/banco/comun.lua` (`Cam:_mover`, modo `"ruta"`). Solo lo usa
`prueba_158_desvio` (el seguidor tiene su propio caminante).

### 3. `prueba_158_desvio` c): la prueba no podía distinguir el error de antes
No era el seguidor ni el buscador. A los 2 s la flecha apunta al gancho que da el camino junto a la posada de
Villadorada (30 yd al oeste antes de subir al noreste); «salirse 56 yd a su izquierda» dejaba al jugador **55 yd al sur
de donde empieza el camino, detrás de él**. De ahí, volver hacia la posada **es** el camino bueno (767 yd; por el inicio
viejo, 782), y la prueba lo medía contra la ruta de referencia desde la posada: veía «hacia atrás» (136 muestras) y «al
inicio viejo» lo que era lo mejor, y tampoco habría visto el error de la 1.5.7 (`desde()`). Ahora: sales de lado
respecto a la **meta** (56 yd al oeste-noroeste, con el inicio detrás), y «corrige» / «te regresó» se miden con lo que
falta **por el mejor camino del mapa a pie desde donde vas** (`CAMINO_BUENO` cada 0,5 s, pedido al final), y además la
flecha contra el sentido de ese camino. Se conservan las revisiones contra la ruta de referencia («hacia atrás», «al
inicio viejo»). Resultado: corrige a los 0,0 s, 0 hacia atrás, 0 al inicio viejo, lo que falta no sube (711 → 574 yd en
19,5 s). Archivo: `tools/banco/prueba_158_desvio.lua` (opciones `haciaMeta`, `honesto`).

### 4. El idioma: inglés colado en 7 idiomas (bug real, no de navegación)
Confirmado: con el orden del juego (`BANCO_ORDEN_JUEGO=1`: `Alfa_Idioma` antes que `Alfa`) la serie 1.5.0, escenario
8, falla en de/fr/pt/ru/ko/zh/tw con **143 textos en inglés** («Your guide», «Quests», «About»...). Causa: mientras
carga el motor ya se sabe tu idioma, pero el diccionario del núcleo no existe y `AlfaBase.T` daba el inglés; lo que
`Options.lua` nombra al cargar (páginas, pestañas, secciones) quedaba en inglés y los módulos, que llegan después, en tu
idioma. Arreglo en `motor/Alfa/Interfaz/Textos.lua` (`B.T`): antes del núcleo lee el **mismo paquete de idioma** que
leerá el núcleo (`AlfaNucleoIdiomas[loc]`; si aún no está, lo pide una vez con `LoadAddOn("Alfa_Textos_<loc>")`, como
ya hace `Alfa_Nucleo/CargaIdioma.lua` al cargar). Con eso: 10 de 10 idiomas bien en el orden del juego (y en el de
siempre). `tools/prueba.py` corre ahora la serie 1.5.0 con `BANCO_ORDEN_JUEGO=1` (las demás escenas, con el orden de
siempre).

### 5. Lo que el planificador pidió al seguidor (sin dueño desde que el equipo 3 terminó)
`motor/Alfa/Viaje/Seguir.lua`:
- **`V.AnotarCaminata`**: cuando la flecha toma un camino fino (`listo`, de Senderos) se le dice al plan, una vez por
  camino; si `cambia` (≥ 300 yd y 25 % de lo que suponía) → `S.sucio` (se rehace el plan una vez).
- **`V.Caminata` mientras busca**: con la flecha derecho («buscando», «espera», «sin camino a pie») el **tiempo** sale de
  las veces que la caminata del plan es la recta (`S.factorRecta`, medido a lo más cada 10 s o 100 yd, sin basura de
  más); la distancia que enseña sigue siendo la recta (es a donde apunta). Lo usan `S.Remaining` (con tramos),
  `V.SegundosFlecha` y `Arrow.lua` (`tiempoSinRuta`, con `V.FactorRecta()`), así la flecha, el rastreador y Hoy dicen lo
  mismo. Medido: Theramore → Dirge buscando, 708 s (la caminata del plan, 4 957 yd medidos) en vez de 609 s (la recta ×
  1,25).
- Prueba: `tools/banco/prueba_158_navegacion.lua` (era la plantilla vacía de `nueva_version.py`): 1) tras el camino de la
  flecha, el plan de Theramore a Dirge dice «4957 yd (medido)» = lo que mide la flecha (antes «5211 yd (tabla)»);
  2) buscando, la flecha dice el tiempo del plan; 3) el minimapa cambia de camino en el mismo cuadro que la flecha
  (ver 8b). **Falla con HEAD** (`falla_antes.py`).

### 6. Pruebas viejas que «ya no aplicaban»: al diseño nuevo, conservando lo que cuidaban
| Prueba | Qué cuidaba | Cómo quedó |
|---|---|---|
| `prueba_149_eta` 1, 2, 3, 6 | el tiempo de la flecha en línea recta (a tu paso, montado, secretos, tras un salto) | quitaba `V.Camino`, que el seguidor ya no usa; ahora «Caminar por caminos de verdad» apagado (`nav.navRouting`): derecho a cada parada, sin aviso, como en la 1.4.9 |
| `prueba_150_senderos` 1 | la flecha sigue un camino que no es la recta | «el primer punto del camino a > 8,6° de la recta» medía la forma del camino: el alisado nuevo lo deja a 5°. Ahora: el camino entero se aparta > 50 yd de la recta (la puerta de la muralla queda a ~93) y la flecha apunta a su punto que sigue (se conserva) |
| `prueba_150_senderos` 5b | al entrar, un camino largo no se busca entero en plena entrada y luego la flecha toma el de Senderos | el «después» (tope de 2 500 nodos 30 s) ya no existe por diseño (causa raíz 2); lo repartido lo cuidan `150_carga_entrada` 2b y las 158. Ahora: tras la pantalla de carga **nunca la red** y luego el camino de Senderos (< 1,6 × la recta) |
| `prueba_151_navegacion` 11 | un camino viejo no se reusa desde otro piso ni pasado un rato | lo del piso se conserva; «pasados 3 min» era el caché de 120 s de OTRA salida (ya no existe: un camino es de su destino y solo se reusa desde su propio camino). Ahora: pasados 3 min, desde otra salida fuera del camino hallado (60 yd), se busca otra vez |
| `prueba_155_seguir` (NAV3) | nunca quedarse con el respaldo todo el viaje; volver a preguntar al moverte, al salir de un edificio, al cambiar de piso, tras un fallo de paso; nunca en bucle | el respaldo ya no es la red sino «derecho, sin camino a pie». Con un `V.PedirCamino` falso pasan los 11 pasos **después de arreglar dos cosas del código** (abajo) |
| `prueba_155_viajes` 3 | la flecha pide el camino al piso de la torre | ahora la altura va en `op.z2` de `V.PedirCamino` (el falso no cuenta las preguntas de solo leer) |

Lo que `prueba_155_seguir` destapó en el código (`Seguir.lua`, y `op.otraVez` en `Buscador.lua`):
- Tras un fallo, el seguidor solo volvía a preguntar al moverse 25-60 yd: **salir de un edificio, cambiar de piso o un
  fallo de paso** (un error; no «sin camino», «lejos», «sin datos» ni la red larga, que desde el mismo lugar dan lo
  mismo) ya no hacían nada (NAV3 de la 1.5.5 se había perdido). Ahora `senalFallo` (techo, piso ≥ 6 yd, o 20 s × k tras
  un fallo de paso; k dobla con cada fallo, hasta 8) pregunta otra vez sin moverte, con `op.otraVez` para que el
  buscador busque aunque no te hayas movido sus 25 yd.
- **Los fallos seguidos de un destino doblaban la espera del siguiente**: `S.fallosSeguidos` no se reiniciaba al cambiar
  de destino (un destino sin camino a pie hacía esperar hasta 8 veces más los reintentos del que sigue).

### 7. Serie 1.5.0, escenario 9 (decisión del coordinador)
Protestaba porque tras entrar cargaban `Alfa_Senderos_Kalimdor_Puertas` y 3 «franjas» (2 franjas y el grafo). Ahora
acepta, con comentario, el grafo de puertas del continente donde estás y, además de la franja donde estás, la de la
caminata de la flecha (su salida y su fin); nada más del mapa a pie ni de otro continente. Medido: `Kalimdor_3` (donde
estás) y `Kalimdor_2` (el fin de la caminata). Que sea **tras la intro y repartido** ya lo hace el buscador
(`Senderos.lua` `puedeCargar`: 8 s tras entrar, nunca encima de una animación de Alfa ni en combate; cada paquete en su
cuadro). Archivo: `tools/banco/serie150_rendimiento.lua`.

### 8. Tiempos (las `SOLAS`)
- `prueba_150_carga_entrada` 2b (un pedazo de 9 ms, tope 8; también 7 ms solo): no era la flecha sino
  `V.MedirCaminatas` (lo de fondo del planificador): 1) cargaba la franja **dentro** de su pedazo (`Se.Cargar` en la
  corutina): ahora la pide al repartidor como las búsquedas de la flecha (`job.franja`, en su propio cuadro, y lo de
  fondo espera a que pase la entrada); 2) tomaba **todo** lo que quedaba de N.Tarea (hasta los 8 ms de todo Alfa): ahora
  a lo más `MS_FONDO` = 4 ms. Pedazo más largo: 5 ms (tope 8). `Buscador.lua`.
- `prueba_156_datos` R2 (la lista de objetos de la Enciclopedia en el cuadro 48-59, tope 45; la 1.5.7: 33): medido, la
  búsqueda de la flecha (el destino de siempre del banco, una caminata larga) tomaba 257 ms de N.Tarea en esos cuadros:
  con el buscador nuevo ya no se rinde a los pocos cuadros («lejos», «después»), busca hasta hallarlo. R2 mide la
  Enciclopedia: ahora se abre con la flecha quieta (un rato después de entrar), como en la 1.5.6 y 1.5.7 → cuadro 30-36.
- `prueba_149_viaje` («un camino tardó 17-22 ms», tope 15): 1) el grafo de puertas (un paquete, una vez) caía dentro de
  un `RUN_TIMERS(1)`: ahora se carga aparte con su tope, como la franja (3-4 ms); 2) sin reloj fino el buscador no puede
  medir sus 3 ms y solo cede por cuenta de nodos: la escena pone el reloj de verdad mientras busca (como el juego) →
  11 ms.
- `prueba_158_buscador` y `prueba_158_seguidor` miden ms y segundos con el reloj de verdad: a `SOLAS` (con 8 a la vez,
  el peor cuadro dio 34 ms).
- `prueba_145_opt` («la flecha dejó 76 KB de basura en un minuto», tope 60) lo destapó mi primera versión del tiempo
  mientras busca (una cuenta cada 2 s, tablas nuevas): ahora cada 10 s / 100 yd y tablas reusadas: 57 KB (antes de mi
  cambio, 56).

### 8b. `prueba_158_barco`: «el minimapa no dibuja lo que sigue la flecha» en 1 de 30 (a veces)
Lo que el coordinador apuntó del seguidor. Salió en una de las dos vueltas «finales» de `prueba.py` y no salía sola en 5
vueltas: era de tiempo. Causa: `Lj.Redibujar` (al oír `ALFA_VIAJE_CAMINO`) dibujaba ya el mapa del juego pero al
minimapa solo le despertaba su motor, que dibuja cada 1/15 s; si la muestra de 0,5 s caía en ese rato, la flecha seguía
el camino nuevo y el minimapa el de antes. Medido con una escena que mira el minimapa en el mismo cuadro de cada cambio de
camino: **7 de 14** cambios lo dejaban atrás; con el arreglo (`src/Alfa_Mundo/LineaJuego.lua`: `Lj.Redibujar` dibuja
también el minimapa en ese cuadro; son pocos cambios por caminata) **0 de 13**. Queda como paso 3 de
`prueba_158_navegacion` (8 cambios, 0 atrás). Basura de la flecha en un minuto, igual (57 KB).

### 9. Herramientas que se habían quedado en la 1.5.7
- `tools/guias_caminos.py` cargaba solo `Senderos.lua` y le subía `local TOPE` (ya no existe): **fallaba**. Ahora carga
  el buscador por niveles (SenderosPartes, Senderos, Puertas, Piso, Buscador, en el orden de `Viaje.xml`) y el grafo de
  puertas; con un `--rev` de antes sigue como antes.
- `tools/senderos.py` (la clase `Lua`, que usan `senderos.py lua` y `senderos_revisar.py --comparar`) igual: no
  encontraba `V.Sendero` (ahora vive en `Buscador.lua`). Ahora carga los cuatro archivos y el grafo de puertas.

### 10. Las guías (`guias_caminos.py` → `guias.py`): NO regeneré las guías (para el coordinador)
`tools/guias_caminos.json` cambió (5 849 uniones, 98 sin camino; antes 5 776 y 100; huella del terreno nueva) y ya va
al día (sin el aviso «el terreno de Senderos cambió»). Al regenerar las guías con `python -I tools/guias.py`,
`guias.py --revisar` da **3 problemas**: «a/humano/1: 41 % de la experiencia sale de cazar (tope 40 %)», y enano y gnomo
40,2 %. No es de los caminos: **con el JSON de antes también salen enano y gnomo (40,2 %)**: lo que cambió son los datos de
la 1.5.8 (los 20 vuelos y 7 maestros de vuelo de Forever del equipo 4, los datos del equipo 5). Con los caminos nuevos
el humano baja de 160,7 h a 152,2 h y de 62,3 a 55,9 h de viaje, pero caza más (37,1 → 41,5 %). Ajustar cuánto se caza
es del generador de guías (no de navegación) y no subo el tope a ciegas: **dejé las guías de la 1.5.7** (con el JSON
nuevo, `--revisar` da 0 problemas). Si se quieren guías nuevas, `python -I tools/guias.py` las da tal cual
(determinista) y hay que decidir el tope de caza o afinar el generador.

### 11. Lo demás del cierre
- `python -I tools/andar.py` (4 min): 7 609 caminatas entre 242 lugares, rodeo mediano 1,48 (p90 2,64); `Andar.lua`
  salió **idéntico** al del equipo 4 (el mapa a pie no cambió desde su medida). `legal.py --huellas` después.
- `docs/LEGAL.md`: las máscaras de costa (derivadas del minimapa del juego instalado, como Senderos del terreno; viajan
  máscaras propias en blanco con alfa y `CostaDatos.lua`, ninguna imagen del juego).
- `tools/prueba.py`: línea `BORDES` (`python -I tools/bordes.py --revisar`).
- La Enciclopedia pasa la altura a la flecha: `src/Alfa_Enciclopedia/Datos.lua` (`lugares`: `z = l.z or l.alt`; de ahí
  salen los cinco lugares que dijo el equipo 5).
- `docs/notas-1.5.8/pruebas-juego.md`: `/run print(IsIndoors())` en Ventormenta, Forjaz y Entrañas.
- `CREDITOS.md` (`legal.py --creditos`: faltaban los avisos de los paquetes de puertas y los CMaNGOS de Senderos),
  `legal.py --huellas`, `mapa.py`, `textos.py generar/estado/aldia` (0 faltan, 0 atrasados).

## Corridas de `tools/prueba.py`

Todas sobre `dist/` (`python -I tools/build.py`), sin otras escenas a la vez durante las `SOLAS`.

| # | Árbol | Resultado | Qué falló |
|---|---|---|---|
| 1 | el de los 7 equipos, tal cual (736 s) | con problemas | 149_eta, 149_viaje, 150_carga_entrada, 150_senderos, 151_navegacion, 155_seguir, 155_viajes, 156_datos, 158_buscador (y 158_cima, 158_desvio solas); LEGAL (CREDITOS.md), GUIAS (aviso), MAPA, serie 1.5.0 escenario 9. Las de tiempo, en parte, porque yo corría otras escenas a la vez |
| 2 | con lo de arriba (557 s) | **todo bien** | — (luego cambié `FALLO_DE_FONDO`: hubo que repetir) |
| 3 | final (668 s) | **todo bien** | — |
| 4 | final (646 s) | con problemas | `prueba_158_barco`: el minimapa 1 de 30 (ver 8b: arreglado en `LineaJuego.lua`) |
| 5 | con el arreglo del minimapa (672 s) | con problemas | solo `MAPA: docs/MAPA.md atrasado` (cuenta líneas de cada carpeta: cambió con mi prueba y con lo que el coordinador escribía a la vez); `mapa.py` otra vez |
| 6 | igual (560 s) | **todo bien** | — |
| 7 | igual (510 s) | **todo bien** | — |

**Las dos últimas (6 y 7) seguidas: «RESULTADO: todo bien».**

## Archivos que toqué

- **Código del juego:** `motor/Alfa/Interfaz/Textos.lua` (`B.T` con el paquete de tu idioma);
  `motor/Alfa/Viaje/Seguir.lua` (`anotarCaminata`, `factorBusca`/`S.factorRecta`/`V.FactorRecta`, `senalFallo` y
  `pisoYTecho` antes de `sinCamino`, `S.fallosSeguidos` por caminata, `FALLO_DE_FONDO`); `motor/Alfa/Viaje/Buscador.lua`
  (`op.otraVez`, la franja de `V.MedirCaminatas` en su cuadro, `MS_FONDO`); `motor/Alfa/Nav/Arrow.lua`
  (`tiempoSinRuta` con `V.FactorRecta`); `src/Alfa_Enciclopedia/Datos.lua` (`z = l.z or l.alt`);
  `src/Alfa_Mundo/LineaJuego.lua` (el minimapa se redibuja en el mismo cuadro que cambia el camino).
- **Banco:** `tools/banco/comun.lua` (el caminante dobla en arco); `prueba_158_cima.lua`, `prueba_158_desvio.lua`,
  `prueba_158_navegacion.lua` (nueva de verdad); `prueba_149_eta.lua`, `prueba_149_viaje.lua`,
  `prueba_150_senderos.lua`, `prueba_151_navegacion.lua`, `prueba_155_seguir.lua`, `prueba_155_viajes.lua`,
  `prueba_156_datos.lua`, `serie150_rendimiento.lua` (cada cambio con su comentario «1.5.8 (integración)»).
- **Herramientas:** `tools/prueba.py` (serie 1.5.0 con el orden del juego, línea BORDES, `SOLAS` + buscador y
  seguidor); `tools/guias_caminos.py` y `tools/senderos.py` (cargan el buscador por niveles).
- **Generados:** `tools/guias_caminos.json`, `CREDITOS.md`, `tools/huellas.json` (`legal.py --huellas`),
  `docs/MAPA.md`, `docs/SIN-POLESTAR-INVENTARIO.md`, `src/Alfa_Nucleo/Idiomas/*` (`textos.py generar`, sin cambios de
  textos míos). `src/Alfa_Viajes/Andar.lua`: `andar.py` lo volvió a medir y salió idéntico (el mapa a pie no cambió
  desde la medida del equipo 4). Las guías (`src/Alfa_Guias*`): las de la 1.5.7, sin tocar (ver 10).
- **Documentos:** `docs/LEGAL.md` (máscaras de costa), `docs/notas-1.5.8/pruebas-juego.md` (`IsIndoors()`), este.

## Lo que queda (no lo arreglé; para el coordinador)

- **Las guías** (punto 10): regenerarlas con los datos de la 1.5.8 pasa el tope de caza en tres rutas de la Alianza;
  hace falta decidir el tope o afinar `tools/guias.py`.
- **`prueba_158_desvio` a), una vez** (de unas 12 vueltas): a 30 yd del camino, 3 de 450 muestras de la flecha a ≥ 90° de
  la ruta, en la vuelta en que el camino rehecho desde ti llegó un cuadro más tarde (t = 2,1 s en vez de 2,0). No lo
  pude repetir en 9 vueltas más (sola y dentro de `prueba.py`). Si vuelve a salir, mirar `Sg.Alcanzar` justo al
  cambiar de camino.
- **El minimapa junto al camino** (`prueba_158_desvio` a, sin revisión): a 30-40 yd del camino, con la vista recta, el
  minimapa dibuja de ti a la mira (hasta 150 yd adelante) y el comparador del banco lo cuenta como «otra» (27 de 90);
  la línea del mapa sale de tu proyección y da «igual». Es lo que hace la flecha; si se quiere que el comparador lo
  acepte, que reste ese primer tramo como hace con la línea.
- `/alfa viaje` podría decir «Línea = flecha (camino N, fuente, estado)» con `V.CaminoFlecha()` (idea del equipo 3).
- Aviso visual de `prueba.py` (no es falla): `pagina-inicio`, `pagina-lya` y `ventana-reporte` cambiaron desde la 1.5.7
  (las notas y lo nuevo de la 1.5.8); no corrí `regresion.py --aceptar`.

## Qué revisar en el juego (además de `pruebas-juego.md`)

1. **Un jugador en alemán (o francés, etc.)**: abre la ventana de Alfa: «Tu guía», «Acerca de», «Lo que cambiaste» y las
   pestañas de Ajustes salen en su idioma, no en inglés, y no hay pestañas repetidas.
2. **Mientras la flecha busca** (los 8 s tras un /reload): el tiempo bajo la distancia es el del plan (en el caso de
   Toxic, ~11-12 min a pie, no «10 min»).
3. **Sin camino desde dentro de un edificio**: sal por la puerta: la flecha vuelve a buscar en 1 s (antes, hasta que
   caminabas 25-60 yd).
4. Con `/alfa viaje`, el tramo a pie dice «medido» tras unos segundos con la flecha puesta.
