# 1.5.5 — Equipo C: Senderos (costuras, puerto del este, Ventormenta y caminatas largas)

Prueba nueva: `tools/banco/prueba_155_senderos.lua` (10 pasos). `python -I tools/falla_antes.py --ver prueba_155_senderos.lua`:
**falla con HEAD en los pasos 1, 2, 2b, 5b y 5c** y pasa con lo de ahora (0 errores, `ALFA_DIST=dist155-c`).

## 1. Costuras: causa de cada una y qué cambió

Las encontré con herramientas de diagnóstico sobre los pisos finos (1,04 yd) de cada pedazo, rehaciendo el pedazo
con `senderos_suelo.pisos_de_pedazo` y siguiendo el camino de los bots columna por columna.

| Costura | Causa en los datos del juego | Arreglo |
|---|---|---|
| **Forjaz** (tramos 461→479 y 479→724) | A las puertas, el paso entre dos estorbos (una columna de 11 yd y algo de ~5 yd) solo se toca **por la esquina** de dos columnas finas. Las columnas finas solo se unían por el lado, así que el rincón de adentro (445 columnas) era otra zona. | `tools/senderos_suelo.py`: `_diagonales` une pisos de columnas que solo se tocan por la esquina, **solo si ninguna de las dos columnas de en medio deja pasar ya** (donde no hacía falta no cambia nada). Una pared de verdad, aunque vaya en diagonal, ocupa columnas que se tocan por el lado (cada columna que toca un triángulo queda ocupada), así que no se cuela. `senderos_celdas.py`: las diagonales unen nodos (no cuentan para «abierta»). |
| **Meseta de Kalimdor** (tramo 492→496, punto (-251, -4010), antes «sinDatos») | Un sendero angosto tallado en un risco: cada cuadro del terreno son 4 triángulos y la pendiente de la columna fina era la **más fuerte de los dos triángulos que la tocan** (75-82° junto a uno de 26-37°): el sendero salía sin piso y la meseta quedaba en una zona de 66 nodos (no se empaca). | `tools/senderos_terreno.py`: `_pend_celda` = la pendiente del triángulo donde cae el centro de la columna; si cae justo en la diagonal entre dos (la mitad en cada uno), el **promedio** de los dos. (Probé también «el más suave» en la diagonal: mismos tramos hallados, pero abre más laderas; me quedé con el promedio, más prudente.) |
| **Ventormenta** (bug de Toxic, ver 3) | Bajo la ciudad hay terreno escondido (z 59,5) que es otra zona (8 191 nodos); las calles son pisos del edificio (WMO) a ~94-100. | En el buscador (ver 3), no en los datos. |
| **Muralla de Cringris** (1245/1246/1254→1258) | Pared de verdad: una fila continua de columnas sin piso a lo largo de la muralla, en el agua baja de los dos lados. Los bots de CMaNGOS la cruzan (geometría clásica). | **No se abre** (como Dalaran). La prueba lo vigila (paso 4). |
| **Dalaran** | Cerrada por su cúpula. | Sigue cerrada (paso 3). |
| La Masacre (420→431, 6,3× los bots) | Un muro bajo (3-5 yd) continuo en la geometría de Forever; los bots pasan (geometría clásica). Bajarlo de un salto se puede en el juego, pero el mapa a pie no tiene lados de un solo sentido. | No se abre (ver pendientes). |
| Roca Negra, rincones de Orgrimmar | Con los datos nuevos todos los tramos de los bots de esas zonas tienen camino (los de la 1.5.2 eran diagonales y laderas). | — |

Lo demás de la extracción no cambió (mismos `ALTO`, `ESCALON`, `PEND_MAX`, columnas de 1,04 yd, celdas de 8,33 yd, formato v5).
Las diagonales entre pedazos vecinos no se agregan (solo dentro de un pedazo; ver pendientes).

## 2. El puerto nuevo del este (zona 2548, mapa 0, ~(-8232, -5801))

Ya estaba en Senderos (pedazos 42_47 y vecinos, extraídos del juego instalado) y **unido a tierra firme a pie**:
desde el muelle del barco a Puerto Bonvapor (`Transportes.lua` 11391: -8229,2, -5787,5, z 6) se llega **sin nadar**
a 803 452 nodos, entre ellos Lago Bermejo y las Estepas. Del pueblo al muelle: 399 yd (la recta, 300). Lo cubre el
paso 5 de la prueba (y el 5c, Lago Bermejo → el muelle). No hizo falta incluir nada.

## 3. Ventormenta → la Abadía de Villanorte (bug de Toxic, encargo del coordinador)

- **Causa:** la ruta que vio Toxic es la **red de antes** (bots de CMaNGOS): puerta → (-9341, 165) → Villadorada →
  (-9104, -70) → Abadía, ~1 600 yd, **2,6 veces la recta**. La flecha caía a ella porque Senderos decía «sinCamino»:
  sin tu altura (el juego da z = 0), el piso de salida se adivina con «adentro o afuera» y **afuera se quedaba con el
  terreno**; en Ventormenta eso es el suelo escondido bajo las calles, otra zona → «sin camino» al instante.
- **Arreglo** (`motor/Alfa/Viaje/Senderos.lua`, `buscar`): si el piso escogido no se une con la llegada, cuentan los
  otros pisos de ahí que sí se unen (`b.otroPiso`). Es general (toda ciudad o puente sobre el terreno).
- **Segundo encargo (altura dada):** con una altura que no calza con ningún piso (entre el suelo escondido y la calle)
  el más cercano era el escondido. Ahora, si ese no se une con la llegada, se elige **de los que tienen camino, el más
  cercano a tu altura** (`cercaEnAltura`). Paso 5b: altura 75 en la calle → antes «sinCamino», ahora 1 131 yd
  (comprobado con la condición vieja en el dist: falla).
- **El 1,3× que pidió el coordinador no se puede:** en línea recta entre la puerta y la Abadía hay una sierra de ~250 yd
  de alto (de z 72 a z 316; sin celdas pisables en medio). El camino a pie la rodea por el puente de Villanorte:
  desde el Distrito de Mercaderes 1 098 yd (1,45× la recta), desde la puerta 895 yd (1,49×). La prueba exige < 1,6× y
  falla con HEAD («sinCamino»: la red de antes, 2,6×).
- Lo que no era: el costo de pueblos enemigos (Ventormenta no cuenta para la Alianza), `P.Rodeo` ni el preferir caminos.

## 4. Caminatas largas («lejos», encargo del coordinador)

- **Medido** con 41 caminatas de 1 500 a 4 500 yd entre puntos de los bots + Lago Bermejo → el puerto del este, en el
  banco con la red de antes armada: **antes 21 con camino, 20 «lejos»** (el tope de 120 000 celdas; la flecha seguía la
  red de antes entera). **Ahora 38 con camino, 3 «lejos».** Lo que ya tenía camino sale igual.
- **Por qué:** con prisa (W = 1,2) y caminos a 0,8 por yarda, la búsqueda se mete en cada hondonada detrás de un cerro o
  un lago rumbo a la meta. Con W = 1,0 revisa la mitad de celdas en las largas (Lago Bermejo → puerto: 84 000 contra
  186 000) y halla más caminos; en las cortas W = 1,2 sigue siendo mejor (la mitad de celdas), así que solo cambia
  desde 1 200 yd en línea recta (`W_LARGA`, `LARGA`).
- **Corredor:** si aun así una caminata larga llega al tope, otra vuelta **por el corredor de la red de antes**: las
  celdas a ~200 yd (bloques de 8 celdas, 3 a cada lado) del camino de la red, con **lo que falta por ese camino** como
  estimación (con la línea recta el A* llenaba las vueltas del corredor). Solo después del tope: lo que hoy se halla no
  cambia. `Se.medidas.porCorredor` las cuenta. La red de antes solo se usa si ya está armada (`P.caminos`) y nunca en
  combate.
- **Rendimiento:** `prueba_150_carga_entrada`: la búsqueda de la entrada (Baldíos, 3 291 yd en recta) revisa 16 140
  celdas (antes 27 432), 199 ms buscando (antes 250-352) y el camino mide 3 797 yd (antes 4 002); cargar el paquete
  28 ms (antes 26-36). `prueba_145_opt`: la flecha caminando un minuto deja 43 KB (tope 60).
  **Ojo:** «entrar tardó» de `prueba_150_carga_entrada` (tope 734 ms) falla hoy en mi PC **también con HEAD** (1 190 ms)
  por la carga de los otros equipos corriendo a la vez; con lo mío, 900-980 ms en las mismas condiciones. Hay que volver
  a medirla con la PC tranquila.
- Lo que no se hizo: búsqueda jerárquica por pedazos o zonas en el paquete (costaría ~20 % más de tamaño; el
  presupuesto era 5 %).

## 5. Tamaños (solo los `Mapa*.lua`)

| Paquete | 1.5.4 | 1.5.5 |
|---|---|---|
| Alfa_Senderos_Este | 4 501 612 B | 4 674 012 B (+3,8 %) |
| Alfa_Senderos_Kalimdor | 5 368 244 B | 5 571 092 B (+3,8 %) |
| Alfa_Senderos_Zephras | 177 075 B | 184 807 B (+4,4 %) |

Crecen porque hay más pisos y más zonas pequeñas que ahora sí llegan a 200 nodos. Empacado de uno en uno
(`empacar 0`, `1`, `2991`). Después, `python -I tools/legal.py --huellas` → `LEGAL: 0`.

## 6. senderos_revisar --comparar (con `.venv`)

| | HEAD (1.5.4) | 1.5.5 |
|---|---|---|
| Reinos del Este, 400 tramos | 398/400; mediana 0,96, p90 1,06 | **400/400**; mediana 0,94, p90 1,05 |
| Kalimdor, 400 tramos | 397/400; mediana 0,95, p90 1,08 | **400/400**; mediana 0,94, p90 1,06 |
| Reinos del Este, todos (896) | 891 | **893** (faltan los 3 de la Muralla de Cringris: pared de verdad) |
| Kalimdor, todos (808) | 803 | **807** (falta 1504→1512, «lejos» en el banco de Python, que no tiene la red de antes; en el juego prueba el corredor) |

Comparando tramo por tramo con HEAD, ningún camino sale sospechosamente más corto que el de los bots; los que se
acortaron eran rodeos de 1,5-2,2× los bots que ahora miden lo mismo que ellos.

## Archivos

- `tools/senderos_terreno.py` (`_pend_celda`), `tools/senderos_suelo.py` (`_diagonales`, `_esquina_libre`),
  `tools/senderos_celdas.py` (diagonales en los nodos).
- `motor/Alfa/Viaje/Senderos.lua`: piso de salida que sí se une (`buscar`, `cercaEnAltura`), `W_LARGA`, corredor
  (`armarCorredor`, `estima`, `Se.Corredor`, `Se.RedVieja` para el banco).
- `src/Alfa_Senderos_Este|Kalimdor|Zephras/Mapa*.lua` rehechos (`extraer --rehacer` → `unir` → `empacar`).
- `tools/huellas.json` (legal --huellas).
- `tools/casc.py`: no lo toqué.
- **`tools/banco/prueba_152_senderos.lua` (vieja, ajustada):** su paso 2 usaba el rincón de Forjaz 479→724 como «zona que
  no se une»; ahora sí se une, así que usa la Muralla de Cringris. El 3 (Villadorada → Abadía) acepta 640-770 yd (ahora
  678: sube por una loma junto al puente de Villanorte). El 5 mide contra la 1.5.4. Y quita el viaje de la entrada al
  empezar (su búsqueda, ahora larga, le ganaba el turno a las de la prueba).
- Datos crudos en `fuentes/senderos/` rehechos; dejé la extracción de la 1.5.4 en `fuentes/senderos/_154/` (1,4 GB,
  fuera de git: se puede borrar).

## Escenas viejas corridas (0 errores, dist155-c)
prueba_152_senderos, prueba_150_senderos, prueba_151_navegacion, prueba_150_flecha, prueba_145_opt, prueba_149_viaje,
prueba_141_viaje, prueba_149_flecha, prueba_150_rutas_sanas, prueba_154_naves; prueba_150_carga_entrada con 0 errores
de Senderos (el «entrar tardó» es la carga de la PC, ver 4). También `revisar.py` (sin errores), `sin_polestar.py` (0),
`legal.py` (0), `trampas.py` (0 nuevas). Sin textos ni ajustes nuevos.

## Pendiente (y por qué)
- **La Masacre por fuera** y otros muros bajos: bajarlos de un salto se puede en el juego, pero el mapa a pie solo tiene
  lados de ida y vuelta; un lado de un solo sentido pide cambiar el formato y el A*.
- Diagonales entre pedazos vecinos (solo se unen dentro de un pedazo): casos raros, en el borde exacto.
- 3 caminatas largas de 41 siguen «lejos» (el corredor de la red de antes también se corta); ahí sigue la red de antes.
- Una búsqueda jerárquica de verdad (por pedazos o zonas, precalculada) no cabe en el 5 % de tamaño.

## Para revisar en el juego
1. En el Distrito de Mercaderes de Ventormenta, con la guía en «Compra 5 de Agua de manantial refrescante» (Hermano
   Danil, Abadía de Villanorte): la flecha sale por la puerta y rodea la sierra por el puente de Villanorte; **nunca** baja
   a Villadorada. `/alfa viaje` debe decir Senderos.
2. A las puertas de Forjaz, «Llévame» a la Gran Fundición o al banco: la flecha entra por la puerta (antes, en un
   rincón de la entrada, usaba la red de antes).
3. De Villadorada a la Abadía: el camino nuevo sube por una loma junto al puente de Villanorte; revisar que se camina
   sin atorarse (si no, avisar: es la pendiente nueva de `_pend_celda`).
4. De Lago Bermejo al puerto nuevo del este a pie: la flecha sigue Senderos (puede decir «preparando» unos segundos).
5. Dalaran (por su cúpula) y la Muralla de Cringris siguen cerradas: ahí la flecha usa la red de antes, sin tirones.

## CHANGELOG
- ES: La flecha ya no te hace rodear al salir de Ventormenta: para ir a la Abadía de Villanorte ya no baja hasta Villadorada; toma el camino a pie de verdad, también en otras ciudades construidas sobre el terreno.
- EN: The arrow no longer sends you the long way out of Stormwind: to reach Northshire Abbey it no longer goes down to Goldshire; it takes the real walking path, in other cities built over the land too.
- ES: El mapa a pie conoce más pasos: la puerta de Forjaz, los huecos entre estatuas y columnas, y los senderos angostos que suben por los riscos.
- EN: The walking map knows more ways through: the Ironforge gate, the gaps between statues and pillars, and narrow trails up the cliffs.
- ES: Las caminatas largas (de Lago Bermejo al puerto nuevo del este, por ejemplo) ya tienen su camino a pie completo en vez del camino aproximado de antes.
- EN: Long walks (from Lakeshire to the new eastern port, for example) now get their full walking path instead of the old rough route.
