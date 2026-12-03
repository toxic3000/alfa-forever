# 1.5.8 — Equipo 2: el buscador (Senderos por niveles)

Build en `dist158-buscador`. Dueño de `motor/Alfa/Viaje/Senderos.lua` y de los archivos nuevos del buscador en
`motor/Alfa/Viaje/` (`Buscador.lua`, `Puertas.lua`, `Piso.lua`). Ideas de la 1.4.6 reimplementadas desde la descripción
de `analisis-anterior.md` (HPA\*, una búsqueda por meta, alcanzar al jugador, piso por continuidad, jalar la cuerda), con
código propio; nada de `upstream/` abierto.

## Contrato (buscador → seguidor y planificador)

Todo en `AlfaViaje` (`V`, en los módulos `N.Viaje`). Coordenadas en **yardas del mundo** (`x` norte, `y` oeste, como
`UnitPosition`), `c` = continente (0 Este, 1 Kalimdor, 2991 Zephras). Nada de esto busca en combate (lo pedido en combate
espera a salir; lo que ya corre sigue con 1 ms por cuadro).

### 1. Pedir un camino: `V.PedirCamino(c, x1, y1, x2, y2, op) -> r | nil, motivo`

- **Una búsqueda por destino**: la llave es la llegada (continente, celda de 8,33 yd de `x2, y2` y piso `op.z2`). Pedir
  otra vez el mismo destino desde donde sea devuelve **la misma `r`**; moverte nunca la tira ni la reinicia.
- `x1, y1` = desde dónde (tu lugar). Si ya hay camino y estás a ≤ `V.ALCANCE` (25 yd) de él, no se busca nada. Si estás
  más lejos (te saliste, o el camino llegó tarde y te fuiste), se **rehace desde ti** en el fondo (`r.rehaciendo = true`)
  y mientras tanto `r.pts` sigue siendo el camino de antes. Con el grafo de puertas rehacer cuesta poco: lo de la llegada
  ya está calculado. Una búsqueda en vuelo **nunca** se tira: si termina y ya no estás cerca de su camino, se rehace
  desde donde estés (otra vez sin tirar nada).
- `op` (todo opcional):
  - `z2`: altura del destino (el piso de llegada en ciudades con pisos).
  - `urgente` (de fábrica `true`): la flecha. Su búsqueda tiene **presupuesto propio**: 3 ms por cuadro (1 en pelea)
    aunque el resto de Alfa (`N.Tarea`) ya gastó su cuadro (se anota en `N.Tarea`, no se recorta). Lo no urgente (el
    plan, medir) usa lo que deje `N.Tarea`.
  - `alCambiar = fn(r)`: se llama en el cuadro en que sube `r.version` (forma lista, más camino fino, camino listo,
    falló). El seguidor la usa para volver a mirar sin esperar su muestra.
  - `leer = true`: **solo lectura**: devuelve la `r` que ya exista para ese destino (de cualquiera) o `nil, "sinCache"`.
    Nunca empieza una búsqueda ni carga un paquete (para dibujar los tramos de después en el mapa).
- Devuelve `nil, motivo` solo si la pregunta no sirve: `"punto"` (números malos) o `"sinCache"` (con `leer`).
- La de la flecha corre su primer pedazo (3 ms) **en el mismo llamado**: una caminata corta (< 1 200 yd: plana, con tope
  de 6 000 nodos) suele salir ya «listo», y «sinCamino» por zonas sale al instante si los pedazos de las dos puntas ya
  están leídos (0 celdas). Lo demás, un pedazo por cuadro.

### 2. Lo que dice `r` (la misma tabla, viva; solo se lee)

| Campo | Qué es |
|---|---|
| `r.estado` | `"buscando"` (todavía sin nada; flecha recta) · `"forma"` (la forma de la ruta, al instante) · `"listo"` (camino fino entero) · `"fallo"` (no hay camino: flecha recta y reintento) |
| `r.version` | número; sube **cada vez que cambia `r.pts` o `r.estado`**. Empieza en 1 |
| `r.pts` | `{ x1, y1, x2, y2, ... }`, del lugar desde donde se buscó hasta la llegada. **Una tabla nueva por versión; nunca se modifica** (se puede guardar sin copiar). `nil` en `"buscando"` y en `"fallo"` sin red corta |
| `r.yardas` | largo de `r.pts` |
| `r.fino` | en `"forma"`: cuántos puntos del principio de `r.pts` ya son camino fino (lo demás es recta entre puertas). En `"listo"` = todos |
| `r.fuente` | `"senderos"` · `"forma"` (puertas, mientras llega lo fino) · `"red"` (último recurso: solo en `"fallo"` y solo si la red de los bots mide ≤ 1,6 × la recta) · `nil` |
| `r.motivo` | en `"buscando"`: `"esperando"` (el paquete del mapa a pie aún no llega: al entrar o tras /reload, 8 s; tras un barco, un portal o una mazmorra, 1,5 s; una franja se carga siempre en su propio cuadro, fuera de la búsqueda) · `"combate"` · `nil`. En `"fallo"`: `"sinCamino"` (no se une: otra zona) · `"sinDatos"` (fuera del mapa a pie) · `"lejos"` (sin grafo de puertas y la búsqueda plana llegó a su tope) · `"error"` |
| `r.reintento` | en `"fallo"`: `GetTime()` a partir del cual una pregunta nueva vuelve a buscar **si además te moviste ≥ 25 yd** del lugar del fallo (15 s; «sinCamino» por zonas: al cambiar de celda, sin esperar) |
| `r.rehaciendo` | `true` mientras se rehace desde tu lugar nuevo (`r.pts` sigue siendo el de antes) |
| `r.desde` | `{ x, y }` de donde salió la búsqueda de `r.pts` |
| `r.tx, r.ty, r.c` | la llegada pedida |

### 3. Alcanzar al jugador: `V.CaminoDesde(r, px, py, out, lejos) -> pts, yardas, i | nil, yardas al camino`

El camino de `r` **desde tu proyección** sobre él (la más adelantada a ≤ `V.ALCANCE` yd, mirando desde lo ya caminado
hasta 60 yd adelante): `pts[1..2]` = tu lugar, `pts[3..4]` = el punto del camino que sigue a tu proyección, … hasta la
llegada. Nunca regresa al inicio viejo. `i` = el índice (en `r.pts`) del punto que sigue. Si estás a más de
`V.ALCANCE` del camino: `nil, yardas al camino` (y la próxima `V.PedirCamino` lo rehace desde ti); con `lejos = true`,
de tu lugar a un punto del camino 10 yd adelante de tu proyección y de ahí lo que sigue (nunca atrás). El seguidor puede
hacer su propia proyección sobre `r.pts`; esto es para quien no la tenga (el `V.Camino` de antes la usa).

### 4. Soltar: `V.SoltarCamino(r)`

Deja de buscar ese destino y suelta sus tablas (otro destino, se acabó la caminata). Con un destino nuevo la flecha no
necesita soltar el viejo: se guardan los 4 últimos y el más viejo se suelta solo.

### 5. Vista recta: `V.VistaRecta(c, x1, y1, x2, y2) -> bool`

¿Se puede caminar derecho de un punto al otro? Las celdas que cruza la línea, unidas paso a paso **en cualquier piso**
(sigue la superficie), sin entrar a nado si la salida no nada, ni a un suelo más caro, ni a un pueblo enemigo. Hasta 150
yd (más lejos: `false`). Barata (sin búsqueda) y **solo con pedazos ya leídos** (si no, `false`: nunca lee en el cuadro
de quien pregunta).

### 6. Costo rápido para el planificador

- `V.CostoCaminar(c, x1, y1, x2, y2) -> yardas, exacto` — **síncrona y barata** (se puede llamar cientos de veces por
  plan; no lee el mapa). `yardas` = lo que se camina por el mapa a pie si ya se midió hacia esa llegada (o desde esa
  salida: es de ida y vuelta) con `V.MedirCaminatas` (`exacto = true`), si no la recta × 1,3 (`exacto = false`).
- `V.MedirCaminatas(c, x2, y2, lista, alTerminar)` — **muchos a uno** en el fondo (no urgente): `lista = { {x, y}, ... }`
  (los vuelos, muelles, portales y tu lugar); una sola búsqueda hacia atrás desde la llegada sobre el grafo de puertas
  (hasta 4 000 yd de recta; solo el grafo de puertas y el pedazo de la llegada: nada del mapa fino de cada punto, que
  cargaría franjas lejanas). Al terminar, sus costos quedan para `V.CostoCaminar` (exactos), se llama
  `alTerminar(c, x2, y2)` y sale el mensaje `ALFA_VIAJE_COSTOS (c, x2, y2)`. `V.CostosVersion()` sube con cada medida
  nueva (para la llave de la ruta guardada).
- Precisión: costo puerta a puerta exacto; la punta de cada lado se aproxima (recta × 1,1 a las puertas de su pedazo, sin
  búsqueda): error típico < 5 % en caminatas de más de 1 km.

### 7. Tu piso: `V.MiPiso() -> R, C, capa | nil`

(`V.Piso()` ya existe en `Seguir.lua`: «up»/«down» del destino; este es otro.)

El nodo del mapa a pie donde estás, seguido por continuidad (Forever no da tu altura): cada 0,25 s si te moviste ≥ 1 yd,
el nodo de tu celda unido al de antes (sube ≤ 4 yd, baja lo que sea); al no saberlo (entrar, /reload, saltos de > 30 yd)
se siembra con `IsIndoors()` y nunca en una zona escondida. `V.PedirCamino` lo usa solo como salida; el seguidor puede
llamarlo en cada muestra (barato) para que no se pierda.

### 8. Lo de antes sigue (mismo nombre, por dentro el buscador nuevo)

`V.Sendero`, `V.Camino`, `V.FuenteCamino`, `V.SenderosListos`, `V.SenderosPendiente`, `V.SenderoMeta`,
`V.SenderosMedidas` siguen con la misma firma para no romper a nadie mientras el seguidor cambia:
- `V.Camino(c, x1, y1, x2, y2, out, z2)` = `V.PedirCamino` + `V.CaminoDesde(r, x, y, out, true)`: el camino **desde tu
  proyección** (nada de `desde()` al inicio viejo); si estás a más de 25 yd de él (te saliste, o llegó tarde) mientras se
  rehace desde ti, de vuelta al camino **10 yd adelante de tu proyección**; `nil, "preparando"` mientras busca (también
  al entrar, mientras el paquete llega: nunca la red); la red de los bots **solo** si mide ≤ 1,6 × la recta, y si no,
  `nil, "sinCamino"`/`"sinDatos"` (flecha recta). Sin el tope de 2 500 nodos al entrar, sin corredor.
- `V.Sendero(c, x1, y1, x2, y2, out, alTerminar, z2, op)`: igual, sin la red. Con `P.sincrono = true`, el camino entero
  sin cuadros (las herramientas, `CAMINO_BUENO`, la prueba de ciudades).
- `V.SenderosMedidas()` (= `V.BuscadorMedidas()`): las de siempre (`buscadas`: una por pedido o por rehacer desde ti,
  no por pedazo; `halladas`; `ultima` con `hecha`, `motivo`, `puntos`, `yardas`) + `pedidos`, `rehechas`, `tiradas` (de
  verdad: solo al soltar un destino a medias), `formas`, `porNivel`, `planas` (y `porQuePlana`), `cortas`,
  `peorCuadro` (lo de la flecha en un cuadro), `cuadros`/`cuadrosLargos` (> 4 ms), `peorRepartidor`, `arriba`,
  `ultimaMeta`, `errores`. `V.OlvidarCaminos()` = `P.Senderos.Olvidar(true)`.

### 9. El grafo de puertas y los atributos (equipo 1): lo que manda es `senderos.md`

El buscador lee el formato de `docs/notas-1.5.8/senderos.md` tal cual (§1, §2 y §4): un paquete a pedido por continente
(`AlfaSenderos.PUERTAS[mapa]`, se carga como una franja: en su cuadro, nunca en combate ni recién entrado),
`AlfaSenderos.AgregarPuertas(mapa, { [clave] = base64 }, 1)` con grupos, nodo en 2 bytes, cruces con su costo y la
matriz de cada grupo; los costos de `AlfaSenderos.COSTO` × `AlfaSenderos.PENDIENTE` (se leen, no se copian) y los
atributos de los pedazos finos tras la marca 0xA6 (pendiente, interior, área). Con «interior» el piso de salida se
escoge contra `IsIndoors()`; sin él, primero la zona más grande (las zonas van numeradas por tamaño) y luego «de
edificio». Sin el paquete de puertas, `Pu.Armar` las saca en Lua con las mismas reglas (el banco: `Pu.armarSiFalta`).

### Cuándo cambia de estado (para el seguidor)

```
pedir ──► buscando ──(0,4-1 s: árboles de los dos pedazos + puertas)──► forma ──(pedazo a pedazo)──► listo
              │                                                      │
              └────────────────────────► fallo ◄─────────────────────┘   (recta; reintento a los 15 s si te moviste 25 yd)
listo/forma + te alejas > 25 yd ──► rehaciendo (pts de antes) ──► nueva versión (forma/listo desde ti)
rehacer que falla (un punto sin camino) ──► se sigue con lo de antes 3 s
```

---

## Qué hice

Todo con código propio, escrito desde la descripción de `analisis-anterior.md` (sin abrir `upstream/`). Archivos:

| Archivo | Qué |
|---|---|
| `motor/Alfa/Viaje/Senderos.lua` (reescrito en su mitad de abajo) | Se queda con el MAPA: leer pedazos **en partes que ceden** (cada 256 celdas / 16 registros mira el reloj; el lector guarda su estado al ceder), vecinos, pisos, zonas, atributos del formato 6 del equipo 1 (pendiente, interior, área tras la marca 0xA6), costos de `AlfaSenderos.COSTO × PENDIENTE` (leídos, no copiados), `Se.Buscar(o)` (A*/Dijkstra con **tablas propias de quien busca**: varias búsquedas a medias sin pisarse), `Se.Cadena`, y el **alisado en todos los pisos** (sigue la superficie de celda en celda; nunca por un suelo más caro que lo más caro del tramo, ni a nado si el tramo no nadaba, ni por un pueblo enemigo que no pisaba; al galope 2-4-8… y a la mitad: ~8 rectas por ancla en vez de 60). Fuera: `TOPE_ENTRANDO` (2 500 nodos al entrar), el corredor de la red de los bots, `desde()`, las «hechas» reusadas por salida cercana, la búsqueda única global que se tiraba al moverte 66 yd. |
| `motor/Alfa/Viaje/Buscador.lua` (nuevo) | Los pedidos (uno por destino, nunca se tiran), el repartidor (la flecha con 3 ms propios por cuadro, 1 en pelea, anotados en `N.Tarea` pero no recortados; lo demás con lo que deje `N.Tarea`; un solo pedido urgente: el último de la flecha), la búsqueda por niveles (árbol Dijkstra de la llegada dentro de su pedazo, guardado por pedido; el de la salida; A* sobre las puertas; la forma; el camino fino pedazo a pedazo), el «lo corto, plano» (< 1 200 yd: A* con tope de 6 000 nodos; si no alcanza, por niveles), el primer pedazo de la flecha en el mismo cuadro en que se pide (lo corto y el «sin camino» salen sin esperar), «sin camino» al instante por zonas, el plano de respaldo (sin puertas: 300 000 nodos), alcanzar al jugador (`V.CaminoDesde`), fallo honesto (15 s y 25 yd; «sinCamino» por zonas: al cambiar de celda), la red de los bots solo ≤ 1,6 × la recta, `V.VistaRecta`, `V.CostoCaminar`/`V.MedirCaminatas`, soltar memoria a los 30 s sin buscar, `Bu.LeerFondo` (tu pedazo leído en el fondo), y lo de antes (`V.Sendero`, `V.Camino`…) por encima. |
| `motor/Alfa/Viaje/Puertas.lua` (nuevo) | El grafo de puertas en el formato de `senderos.md` §4 (paquete por continente, cargado en su cuadro; lectura que cede por filas) y `Pu.Armar`/`Pu.Texto`: las mismas reglas en Lua (para el banco y para medir sin el paquete del equipo 1). |
| `motor/Alfa/Viaje/Piso.lua` (nuevo) | Tu piso por continuidad (`V.MiPiso()`, `Pi.NodoEn`). |
| `motor/Alfa/Viaje/Viaje.xml` | Toque fino: los tres archivos nuevos tras `Senderos.lua` (bloque `1.5.8 (buscador)`). |
| `tools/banco/prueba_158_buscador.lua` (nueva) | La prueba del área (abajo). |
| `docs/notas-1.5.8/buscador/` | `arnes_b.py` (el buscador en lupa, síncrono y cuadro a cuadro con reloj fino), `medir.py` (calidad y tiempos), `calidad.json`, `tiempos.json`. |

### Causas raíz que resuelve (de los análisis)

| Causa (análisis) | Qué hace ahora |
|---|---|
| «La búsqueda larga se tira al moverte 66 yd» (anterior C1, envivo C4, caminos C1, plan 3) | Una búsqueda por destino; moverte nunca la reinicia; al llegar tarde, `V.CaminoDesde` te alcanza y, si ya no estás a 25 yd, se rehace desde ti (con el árbol de la llegada guardado: barato). `tiradas` solo cuenta lo soltado a mano (0 en todas las pruebas). |
| «Tope de 120 000 nodos, corredor, red de los bots» (caminos C1/C2, plan 5) | Búsqueda por niveles sin tope: de 3 500-6 000 yd, 168 de 180 con camino de Senderos (antes 42 directos); los 12 que fallan tampoco tienen camino fino (zonas distintas) ni lo tenían en la 1.5.7. Ningún corredor; la red solo ≤ 1,6 × la recta. |
| «30 s tras cada pantalla de carga a 2 500 nodos y la red» (caminos C4, envivo C2, plan 2) | Fuera `TOPE_ENTRANDO`; mientras el paquete llega (8 s tras entrar o /reload; 1,5 s tras otra pantalla de carga) `"buscando"/"esperando"` y la flecha recta; luego la forma y el camino cerca de ti (en los 30 s de la entrada solo se cargan las franjas de la salida y la llegada y el grafo: nada pesado de más). |
| «Re-preguntar cerca de la salida te regresa a ella» (`desde()`, anterior C2, caminos C6) | `desde()` fuera; el camino siempre desde tu proyección (o 10 yd adelante de ella), nunca a la salida vieja. |
| «Presupuesto compartido» (envivo C8) | La flecha con sus 3 ms; sin `POR_CUADRO` si hay reloj fino. |
| «Leer un pedazo no se puede partir: hasta 20 ms» (caminos C7) | Lectura en partes (256 celdas, 16 registros), decodificar puertas por filas. |
| «Ciudades con pisos sin tu altura» (caminos C5, plan 6) | Piso por continuidad; sin altura, primero la zona más grande (el suelo escondido es zona chica) y luego interior (formato 6) o «de edificio»; con `z2` (equipo 5), la llegada es un piso de altura conocida a ≤ 15 yd de la del destino, buscado anillo por anillo (hasta 6 celdas: en Forjaz la celda del PNJ solo tiene la montaña de arriba y la Gran Fundición está a 2-3 celdas); si no hay, el terreno más cercano, y si tampoco, el piso más cercano en altura. Si aun así no se une con tu salida, y solo con `z2`, la llegada más cercana en tu zona a ≤ 3 celdas en un piso de esa altura (Dalaran tras su cúpula y la Muralla de Cringris siguen cerradas). |
| «Sin camino al instante» (1.5.2) | Antes de empezar una búsqueda, si los pedazos de las dos puntas ya están leídos, se miran las zonas sin corutina: «sinCamino» en el mismo llamado, 0 celdas. |
| «No se alisa en ciudades» (anterior C5) | Alisado en todos los pisos con reglas de costo/agua/pueblo. |
| «Memoria: el addon Alfa de 6,4 a 38,3 MB en 36 min» (guardado) | Cada búsqueda larga plana armaba tablas de 100 000+ nodos (y cada 2 s otra); ahora unos miles por pedazo. Medido en el banco: ~4,6 MB asignados hasta tener el camino Theramore → Gadgetzan montado; tras 35 s sin buscar se sueltan los pedazos lejos de ti, las puertas leídas y lo de la llegada de pedidos viejos (+0,4 MB retenidos). `MAX_PEDAZOS` 64 → 48. |

### Antes y después (medido)

Cómo: `docs/notas-1.5.8/buscador/arnes_b.py` (el código de `motor/Alfa/Viaje/` tal cual en Lua 5.1 de lupa, con los
paquetes del mapa a pie de HEAD y el grafo de puertas armado con `Pu.Armar` sobre ellos: 23 963 puertas en el Este,
30 884 en Kalimdor, 819 en Zephras; 0,72 / 0,93 / 0,03 MB en el formato del equipo 1) y `medir.py`. Los de la 1.5.7 y la
1.4.6 son los de `caminos/tiempos.json` (mismos pares, mismo método). La PC estaba compartida con los demás equipos:
los milisegundos «de pared» saltan; el costo por cuadro se mide además en instrucciones de Lua (no depende de la carga).

**Hasta tener el camino fino** (los 52 pares de `caminos/tiempos.py`: los 16 casos y 36 de 1 000-6 000 yd):

| Versión | c/s | Jugador | Mediana / p90 / máx | Hasta la forma (mediana / p90) | Sin camino en 60 s |
|---|---|---|---|---|---|
| 1.4.6 (Polestar_Nav) | 60 | quieto | 3,72 / 6,78 / 10,80 s | — | 0 de 52 |
| 1.5.7 | 60 | quieto | 2,20 / 8,38 / 10,72 s (35 Senderos, 13 corredor, 4 red) | — | 0 de 52 |
| **1.5.8** | 60 | quieto | **0,80 / 1,42 / 1,90 s** (52 Senderos) | 0,60 / 0,80 s | 0 de 52 |
| **1.5.8** | 60 | a pie, otros 6 ms | 0,85 / 1,38 / 1,78 s | 0,60 / 0,78 s | 0 de 52 |
| **1.5.8** | 60 | montado | 0,80 / 1,35 / 2,07 s | 0,58 / 0,77 s | 0 de 52 |
| **1.5.8** | 30 | quieto | 1,70 / 2,70 / 3,77 s | 1,20 / 1,57 s | 0 de 52 |
| **1.5.8** | 30 | a pie, otros 6 ms | 1,63 / 2,90 / 3,80 s | 1,17 / 1,60 s | 0 de 52 |
| **1.5.8** | 30 | montado | 1,67 / 2,87 / 3,80 s | 1,17 / 1,63 s | 0 de 52 |

Una sola búsqueda por destino en todas (`buscadas` 1; `tiradas` 0). Las de la 1.5.7 montado a 30 c/s (envivo):
Theramore → Gadgetzan 26,7 s; Thelsamar → Menethil nunca en 40 s. Ahora 1,7-2,3 s y 1,5-2,4 s.

**El cuadro de la flecha** (presupuesto 3 ms; contado en instrucciones de Lua, 145 000 por ms en esta PC): mediana
2,6-2,9 ms, p99 3,2-4,0 ms, máximo 3,3-4,6 ms en 10 caminatas (Este y Kalimdor, 30 y 60 c/s). La 1.5.7: 9,5 ms de mediana
y hasta 25-29 ms (leer un pedazo de una). En el banco (reloj de 1 ms, PC compartida) 3 de 51 cuadros pasaron de 4 ms.

**Calidad** (los 916 pares de `caminos/calidad.json`, de una vez; «sin tope» = el mejor camino de Senderos de la 1.5.7
sin su tope de nodos, donde se midió):

| Franja | Pares | Con camino | Largo / sin tope: p50 · p95 · máx | Largo / 1.5.7: p50 · p95 | Con camino de Senderos que la 1.5.7 no daba | Que la 1.5.7 daba y ahora no | ms CPU p50 / p90 | Nodos p50 / p90 |
|---|---|---|---|---|---|---|---|---|
| casos | 16 | 16 | 0,983 · 1,002 · 1,002 | 0,993 · 1,001 | 0 | 0 | 110 / 196 | 7 312 / 12 083 |
| 100-400 yd | 180 | 180 | 0,957 · 0,993 · 1,042 | 0,991 · 1,551 | 0 | 0 | 12 / 27 | 189 / 1 086 |
| 400-1000 | 180 | 179 | 0,987 · 1,014 · 1,021 | 0,992 · 1,138 | 6 | 0 | 28 / 143 | 1 290 / 13 166 |
| 1000-2000 | 180 | 174 | 0,997 · 1,013 · 1,036 | 0,995 · 1,020 | 6 | 0 | 97 / 162 | 7 684 / 11 822 |
| 2000-3500 | 180 | 177 | 0,994 · 1,014 · 1,038 | 0,992 · 1,018 | 17 | 0 | 123 / 188 | 8 749 / 11 815 |
| 3500-6000 | 180 | 168 | 0,996 · 1,013 · 1,091 | 0,970 · 1,007 | 42 | 0 | 172 / 244 | 10 359 / 13 058 |

(La 1.5.7 en esas franjas: 1 569 / 29 335 nodos en 400-1000 y 143 185 / 240 002 en 3500-6000; ms 1 797 / 2 983.)

- Los caminos por niveles miden lo mismo que el mejor de Senderos (p95 ≤ 1,02 salvo un 1,09): la puerta de en medio no
  quiebra el camino porque el alisado corre sobre la cadena entera. Nodos por búsqueda: ~8-13 mil (la 1.5.7: 78-240 mil).
- Los 28 sin camino son de zonas que no se unen (islas, cuartos cerrados, y los PNJ de Forjaz tras su mostrador, que
  estos pares piden sin la altura del destino: con ella, la del equipo 5, sí llegan; `prueba_158_ciudades`). La 1.5.7
  tampoco tenía camino de Senderos en ninguno (iban por la red). «sinCamino» sale al instante.
- Lo que sale más largo que la 1.5.7 en lo corto (p95 1,55) son caminos dentro de las capitales (Ventormenta, Orgrimmar,
  Forjaz): la 1.5.7 cortaba por el suelo escondido o por otro piso; ahora va por la calle (sin la altura del destino en
  estos pares; con `z2`, la prueba de ciudades del equipo 7).

### La prueba: `tools/banco/prueba_158_buscador.lua` (falla con HEAD, pasa con esto)

`BANCO_FIEL=1`, reloj fiel, 30 c/s, el jugador camina cuadro a cuadro y la flecha pregunta `V.Camino` cada 0,1 s (como
el juego). Si el paquete no trae el grafo de puertas, la prueba lo arma antes de medir (`Pu.armarSiFalta`, los pedazos de
la caja de cada caminata, sin medir); con el del equipo 1 lo lee como el juego.

| Paso | Exige | HEAD (1.5.7) | Ahora |
|---|---|---|---|
| Theramore → Gadgetzan montado, 30 c/s | camino ≤ 7 s, ≤ 3 búsquedas, < 1,6 × la recta, cuadros de la búsqueda casi todos ≤ 4 ms y ninguno > 30 | nunca en 30 s | 1,7 s, 2 búsquedas, 4 959 yd, 3 de 51 cuadros > 4 ms |
| Tras una pantalla de carga (el Marjal, la captura) | nunca la red de > 1,6 × la recta; camino ≤ 15 s | la red | 2,3 s, nunca la red |
| Re-preguntar cerca del inicio | el punto que sigue no es el inicio viejo ni 15 yd atrás | el inicio viejo (`desde()`) | 31 yd adelante del inicio |
| Ventormenta, Mercaderes → Cocina (`IsIndoors` falso) | no por el suelo escondido (z > 70) | z 59 | capa 2, z 100 |
| Forjaz, al instructor de Cocina | hay camino | «sinCamino» → la red | 346 yd |
| La API nueva | una `r` por destino, forma antes que lo fino, versiones sin tocar, avisos | no existe | forma 1,2 s, listo 1,8 s, 4 versiones |
| Un destino fuera del mapa a pie | «fallo», sin la red larga | — | pasa |
| Memoria | < 16 MB asignados hasta el camino; < 1,5 MB retenidos a los 35 s | — | 4,6 MB; +0,44 MB |

`python -I tools/falla_antes.py prueba_158_buscador.lua`: **sí falla con HEAD** (6 pasos: Theramore montado, tras
entrar, re-preguntar, Ventormenta, Forjaz, la API nueva).

### Las pruebas de aceptación del equipo 7 (primera vuelta: paquetes de HEAD y el grafo armado con `Pu.Armar`)

En `dist158-buscador` con los paquetes del mapa a pie de HEAD (el equipo 1 los estaba rearmando) y su grafo de puertas
armado en Lua con las reglas del equipo 1 (como paquete `Alfa_Senderos_<X>_Puertas`, igual que el suyo), más lo que
los demás equipos tenían en la carpeta común en ese momento (el seguidor ya estaba):

| Prueba | Resultado |
|---|---|
| `prueba_158_montado` | **pasa**: Thelsamar → Menethil a caballo, camino a los 0,8 s (1.5.7: nunca en 40 s), 1 búsqueda; Theramore → Dirge a caballo 1,1 s (1.4.6: 6,1); a pie con 6 ms ocupados 0,9 s. Línea = flecha 79 de 80. |
| `prueba_158_cima` | Encrucijada → Cima del Trueno **pasa** (0,6 s, 4 194 yd; 1.5.7: «lejos» y la red). Cima → Mojache: camino a los 0,9 s, **falla el tope de 2 × la recta**: 7 397 yd = 2,3 ×. Es lo mejor del mapa a pie: el A* fino admisible sin tope (201 049 nodos) da 7 552 yd (2,34 ×). Ver «Para el banco». |
| `prueba_158_ciudades` | **pasa**: Ventormenta, Forjaz y Entrañas (317 PNJ, desde adentro y desde afuera, con la altura del equipo 5): 0 sin camino, 0 al piso equivocado; 110-116 de 122 / 97-98 de 106 / 84 de 89 a ≤ 15 yd de la altura del PNJ. Toxic camina a la Cocina de Ventormenta por las calles (z 100). |
| `prueba_158_caso_toxic` | **pasa**: tras el /reload en el Marjal, camino a los 8,7 s (8 s esperando el paquete al entrar + 0,7 s), 4 388 yd, nunca la red, línea = flecha. |
| `prueba_158_barco` | primera vuelta: camino a los 0,4 s tras el barco, 4 836 yd, nunca la red. Con los paquetes del equipo 1 el paquete esperaba los 8 s de la entrada y la flecha iba recta 8,4 s a más de 90° del camino bueno (tope 3 s): ahora, tras una pantalla de carga que no es entrar ni /reload, espera 1,5 s (`ESPERA_PANTALLA` en `Senderos.lua`) y el camino llega a los 1,9 s. Sigue fallando 1 de 30 muestras del minimapa (equipo 3). |
| `prueba_158_desvio` | b) los desvíos de 30 y 50 yd corrigen en 0,1-0,2 s; el de 80 yd en 3,9 s con el camino nuevo ya listo en el cuadro 0 (el camino óptimo desde 80 yd afuera vuelve primero al camino de tierra: cuesta 0,8 contra 1,0 del suelo; la prueba mide «lo que falta por la ruta de referencia»). c) desvío al empezar: el camino rehecho desde 54 yd al oeste rodea las casas de Villadorada por el otro lado (710 yd por y ≈ −54 en vez de 678 por y ≈ 46): es bueno, pero la prueba lo mide contra la ruta de referencia y ve «nunca corrige» y «hacia atrás». a) junto al camino: el seguidor (equipo 3). |

### Lo que no se pudo (o queda para después)

- **Con los paquetes del equipo 1** (formato 6 con pendiente, interior, alturas exactas; su grafo de puertas): mi lector
  los lee tal cual. En el arnés (sus `src/Alfa_Senderos_*` y `*_Puertas`): Thelsamar → Menethil 4 942 yd por niveles
  (8 296 nodos), Villadorada → Lakeshire 2 747 yd, Forjaz a los instructores 5161 y 5159 por la Gran Fundición (z 506 y
  502, con la altura exacta del bit 3), Ventormenta a la Cocina por la calle (z 100), Dalaran y la Muralla «sinCamino»
  con 0 nodos; montado a 30 c/s, forma a ~1 s y camino a ~1,5 s. Las tablas de arriba son con el grafo armado por
  `Pu.Armar` sobre los paquetes de HEAD (mismo formato; el del equipo 1 pesa 0,5 MB en el Este contra mis 0,72).
- `V.CostoCaminar`/`V.MedirCaminatas` (para el planificador) aproximan la punta de cada lado (recta × 1,1 a las puertas
  de su pedazo) y dan el costo del grafo (yardas-costo: el camino de tierra cuenta 0,8, a nado 3), no yardas puras.
- El piso por continuidad solo se mira cuando alguien pregunta (`V.MiPiso()`, la salida de cada búsqueda): si el
  seguidor no lo llama en cada muestra, tras subir una rampa en una ciudad el piso se siembra de nuevo con la zona más
  grande e `IsIndoors()`. Las áreas (`C_Map.GetAreaInfo` contra `GetSubZoneText`) se leen del paquete pero todavía no
  se usan para sembrar.
- Caminos horneados de las guías (M7 de «anterior»), caídas de un sentido (M11) y pasos en puertas/cuevas: no en esta
  versión.
- En el banco el reloj es de 1 ms (`os.clock` en `fiel.lua`) y la PC estaba compartida: los «peores cuadros» medidos
  en milisegundos saltan; la cifra de verdad del costo por cuadro es la de instrucciones (arriba).

### Para el coordinador

- Archivos: `motor/Alfa/Viaje/Senderos.lua` (mío), nuevos `Buscador.lua`, `Puertas.lua`, `Piso.lua`; `Viaje.xml` (toque
  fino, bloque `1.5.8 (buscador)`); `tools/banco/prueba_158_buscador.lua`; `docs/notas-1.5.8/buscador/` (arnés y
  medidas). Ningún texto nuevo para el jugador (los rótulos del estado los pone el seguidor).
- El equipo 4 (planificador) tocó una línea de `Senderos.lua` (`not n.neutral` en `enemigosPara`, con su marca): la dejé.
- El equipo 3 ya usa `V.PedirCamino` (con `alCambiar`, `leer`), `V.VistaRecta`; el 4, `V.CostoCaminar`, `V.MedirCaminatas`
  y `V.PedirCamino{leer}`.
- **Integración con el equipo 1**: su contrato manda y lo leo tal cual (§1, §2 con el bit 3, §4, §5). Mientras rearmaban
  los paquetes medí con los de HEAD y un grafo armado con `Pu.Armar`; al final corrí con los suyos (arnés y banco: ver
  «Con los paquetes finales del equipo 1»). Falta `tools/senderos_puertas.py revisar` contra mi lector (su decodificador
  de Python es la referencia); mi `Pu.Texto` escribe su formato y mi lector lee el suyo.
- **Cima del Trueno → Mojache** (`prueba_158_cima`) pide ≤ 2 × la recta, y lo mejor del mapa a pie mide 2,3 ×
  (7 317-7 552 yd con 3 227 de recta: el A* fino admisible sin tope da 7 552). Si los bots o la 1.4.6 dan menos, es un
  hueco del mapa a pie (equipo 1); si no, el tope de la prueba.
- Las pruebas viejas de navegación que dependían de lo quitado (el tope al entrar, la red tras un fallo, `desde()`) se
  revisan abajo («Pruebas viejas»).

### Para el banco (equipo 7)

- `prueba_158_buscador.lua` mide tiempos: va en `SOLAS` de `tools/prueba.py`.
- `debugprofilestop()` del banco fiel es `os.clock() * 1000` (`tools/banco/fiel.lua`): en Windows tiene 1 ms de paso, y
  un presupuesto de 3 ms se mide como 3 o 4. Un reloj de `time.perf_counter` (como `PERFIL_RELOJ` de `run.py`) haría
  fieles los «peores cuadros».
- `prueba_158_desvio` c) y b)-80 yd miden lo que falta por **una ruta de referencia fija**; un camino rehecho que rodea
  por el otro lado (igual de bueno) o que vuelve primero al camino de tierra (cuesta 0,8) se ve como «no corrige» /
  «hacia atrás». Medir lo que falta por el camino que sigue la flecha, o la distancia al destino por el mapa a pie
  (`CAMINO_BUENO` desde donde estás), lo distinguiría de un error de verdad.
- `serie150_rendimiento` (escenario 9) pide «una sola franja al entrar» y ningún paquete a pedido que no esté en su
  lista: con la búsqueda por niveles, una caminata larga al entrar carga el grafo de puertas
  (`Alfa_Senderos_<X>_Puertas`, que su cuenta suma como «franja» porque empieza por `Alfa_Senderos_<X>`). Propuesta:
  agregar `Alfa_Senderos_<X>_Puertas` a `A_PEDIDO_TRAS_ENTRAR` (a los 8 s, para la flecha) y no contarlo como franja.
  Las dos franjas que ve (`Kalimdor_2` y `_3`) son la de donde estás al entrar (la precarga de los 8 s) y la de la
  salida de la caminata de la flecha (Durotar, fila 31); en medio de la entrada el buscador no pide otras (las de en
  medio de la ruta esperan a los 30 s). Si la escena quiere «una sola», el jugador del banco debería estar donde empieza
  la caminata, o la cuenta debería separar lo que pide la flecha.
- El destino de la flecha por omisión del banco (una guía, a (1481, 831) en Kalimdor) sigue pidiendo caminos en las
  pruebas que no lo quitan: con el buscador nuevo pasa a ser no urgente en cuanto otra cosa pide uno.

### Qué revisar en el juego (con Toxic)

1. **El Marjal 65,5 66,6 → Dirge tras un /reload** (la captura): a los ~8 s (lo que espera el paquete al entrar) la
   flecha y la línea toman el camino de ~4 400 yd; nunca la vuelta de 30 000 yd. `/alfa viaje` dice una búsqueda, «por
   niveles», `planas 0`.
2. **Thelsamar → Menethil a caballo**: el camino en ~1-2 s (antes nunca, o 20-30 s); la flecha no tiembla al pedirlo.
3. **Ventormenta, Distrito de Mercaderes → instructor de Cocina**: por las calles, no en diagonal por dentro de las casas
   (el suelo escondido). **Forjaz, a la Gran Fundición y al instructor de Cocina** (5159): hay camino y llega abajo.
   **Entrañas**: llega abajo, no a las ruinas.
4. **Salirse 30-50 yd del camino al empezar una caminata**: la flecha no te regresa al punto donde empezó.
5. **Encrucijada → Cima del Trueno (Horda)**: camino de Senderos en ~1 s (antes «lejos» y la red).
   **Bajar del barco Menethil → Theramore** con un destino en Kalimdor: la flecha recta ~2 s y luego el camino (antes 8-10 s
   recta, a veces hacia atrás).
6. **Rendimiento**: `/alfa rendimiento` sin tirones del addon Alfa al pedir caminos largos; la memoria de Alfa no sube
   de 6 a 38 MB en media hora caminando (antes, cada búsqueda larga dejaba 10-25 MB de basura).
7. Si algo sale mal: `/alfa viaje` (o `N.Viaje.BuscadorMedidas()`): `porQuePlana`, `errores`/`ultimoError`, `arriba`
   (puertas de salida, de llegada, vistas), `ultimaMeta`.

### CHANGELOG

- ES: «La flecha encuentra el camino largo en uno o dos segundos y ya no lo pierde al moverte: busca por tramos entre
  pedazos del mapa (primero la forma de la ruta, luego el camino fino) y una sola vez por destino. Nada de vueltas por
  media Kalimdor tras una pantalla de carga, nada de regresarte al punto de salida, y en Ventormenta, Forjaz y Entrañas
  llega al piso correcto. Buscar ya no da tirones ni llena la memoria.»
- EN: «The arrow finds long walking routes in a second or two and no longer loses them while you move: it searches
  between map sections (the route's outline first, then the detailed path) and only once per destination. No more
  detours across half of Kalimdor after a loading screen, no more being sent back to where you started, and in
  Stormwind, Ironforge and the Undercity it reaches the right floor. Searching no longer stutters or fills memory.»

### Pruebas viejas de navegación (con mi build)

| Prueba | Estado | Por qué |
|---|---|---|
| `prueba_150_flecha`, `_157_navegacion`, `_145_opt`, `_156_calidad`, `_152_senderos` (salvo abajo), `_155_senderos` (salvo abajo) | pasan | — |
| `prueba_152_senderos` 3 («recorrió N celdas, antes 673», Villadorada → Abadía) | arreglado: lo de menos de 1 200 yd se busca plano primero (tope 6 000) y solo si no alcanza, por niveles (los dos árboles de pedazo cuestan ~8 000 nodos) | |
| `prueba_155_senderos` 2b (la meseta) | arreglado: con la altura del destino, el terreno del anillo más cercano gana a un piso conocido más lejos | |
| `prueba_151_navegacion` 11 («un camino hallado hace 3 min se reusó») | **ya no aplica** (la coordinación decide si se quita el paso): el caché de 120 s era para caminos de OTRAS salidas; ahora un camino es del destino y se reusa mientras estés a 25 yd de él (rehacerlo daría el mismo). Lo de «desde otro piso» sí se cumple (se rehace si estás bajo techo junto a una salida de afuera). | |
| `prueba_150_senderos` («al entrar el camino de 3 300 yd no esperó») | **ya no aplica**: pide el tope de 2 500 nodos de los 30 s tras entrar, que el plan quita (causa raíz 2). | |
| `prueba_155_seguir` (17 revisiones de la red de los bots y sus reintentos), `prueba_155_viajes` 3 (cambia `V.Camino` para ver la altura que pide la flecha) | **ya no aplican** con el seguidor nuevo (equipo 3: ya no pasa por `V.Camino` ni sigue la red). | |
| `prueba_149_viaje` («una ruta tardó 19 ms», «un camino tardó 16-28 ms») y `prueba_150_carga_entrada` (memoria al entrar 69,6 MB contra el tope de 56,4; un pedazo de 9 ms) | ver abajo | |

**`prueba_150_carga_entrada`** (memoria al entrar): la 1.5.7 asignaba 40,4 MB porque la búsqueda de la flecha al entrar
(Durotar → Sierra Espolón, 5 527 yd) se cortaba a los 2 500 nodos («después», el tope que quita el plan) y la flecha
seguía la red: **no tenía camino**. Ahora lo encuentra al entrar (6 821 yd), y para eso carga la franja 2 de Kalimdor
(el camino pasa por la fila 28) y el paquete de puertas (0,93 MB): 59,7 MB, 3,4 MB sobre el tope de la 1.4.6 (56,4).
Antes de arreglar `V.MedirCaminatas` eran 69,5 MB (leía el mapa fino de cada lugar medido y cargaba las franjas 1 y 4):
ahora solo usa el grafo. Propuesta para el equipo 7: contar aparte lo que la flecha carga para su camino, como ya se
hace con su tiempo.

**`prueba_149_viaje`** («un camino tardó 16-28 ms»): mide la llamada a `V.Camino` y cada `RUN_TIMERS(1)` sin reloj fino
(sin `BANCO_FIEL`: `debugprofilestop()` = 0, la búsqueda solo cede cada 400 nodos); en ese tick entra la carga del
paquete de puertas (≈1 MB, una vez por sesión, como una franja). La ruta («una ruta tardó 19 ms», `V.Estimar`) es del
planificador.

### Con los paquetes finales del equipo 1 (lo que pidió el coordinador)

1. **Bit 3 (alturas exactas)**: leído en `Senderos.lua` (tras las áreas, con el orden de los nodos de más): Forjaz se
   lee a z 502-506, no a 590.
2. **Llegada por anillos y zonas cerradas**: con la altura del destino, los anillos buscan un piso de altura conocida a
   ≤ 15 yd; si la celda del destino ya tiene un piso de altura conocida a su altura (`Se.CeldaCalza`) y no se une con tu
   salida, es «sin camino» (Dalaran, la Muralla); solo si no lo tiene se busca una llegada de tu zona a ≤ 3 celdas, y
   solo en un piso de altura conocida a esa altura (nunca terreno). Arnés con sus paquetes: Dalaran y la Muralla
   «sinCamino» con 0 nodos.
3. **Nada pesado al entrar**: los 30 s tras una pantalla de carga solo carga la flecha, y solo la franja de su salida, la
   de su llegada y el grafo de puertas (para la forma); lo de en medio de una caminata larga y todo lo de fondo (medir
   para el plan, leer tu pedazo) espera a que pase la entrada. Las búsquedas que no salen de su pedazo (los árboles de
   la búsqueda por niveles, el refinado) ya no leen el pedazo de al lado (`Se.Vecinos(..., soloClave)`): no piden la
   franja vecina. Lo que queda: el grafo de puertas (0,5-0,7 MB) carga en cuanto la flecha pide una caminata larga tras
   los 8 s de siempre (1,5 s tras un barco o un portal: ver `prueba_158_barco`); esperar 30 s por él sería la flecha recta 30 s tras cada pantalla de carga (la causa raíz 2) y
   `prueba_158_caso_toxic` pide el camino ≤ 10 s tras el /reload. `V.MedirCaminatas` ya no lee el mapa
   fino de cada lugar (cargaba franjas lejanas). `prueba_150_carga_entrada`: **54,4-55,5 MB** según la vuelta (tope 56,4; antes de esto 69,5),
   y sigue dando el camino al entrar (Durotar → Sierra Espolón, 6 821 yd).
4. **Memoria al leer un pedazo** (`prueba_157_navegacion` 6): sin funciones por lectura, la pendiente/interior solo si
   algún valor no es 0 y el área sin guardar (no se usa todavía): **94,1 KB por pedazo** (tope 108; la 1.5.7, 104).

Con su build (sus `src/Alfa_Senderos_*` y `*_Puertas`): `prueba_158_buscador` 0 errores, `_montado` 0, `_ciudades` 0
(0 sin camino y 0 al piso equivocado en las tres capitales; «a ≤ 15 yd de la altura del PNJ» baja a 58/122 en
Ventormenta y 62/89 en Entrañas porque sin el suelo escondido esas celdas son de un solo piso y no traen altura), 
`_caso_toxic` 0 (camino a los ~9 s del /reload), `prueba_152_senderos` 0, `prueba_155_senderos` 0,
`prueba_157_navegacion` 0 (93,5 KB por pedazo), `prueba_150_carga_entrada` 0 (54,4 MB). `_cima`: Cima → Mojache 7 450 yd = 2,3 × la
recta (el tope de 2 ×: ver arriba). `prueba_152`/`155_senderos` cuentan en `med.nodos` la búsqueda de fondo del destino
por omisión del banco (Tirisfal: 2 761 nodos) mientras esperan; ahora la de fondo va en `med.nodosFondo` (en el arnés:
Villadorada → Abadía 424 nodos, Dalaran 0). `_desvio` c): el camino rehecho desde 58 yd al oeste vuelve por el camino
de tierra junto a la posada (la salida vieja): óptimo desde ahí, pero la prueba lo mide contra la ruta de referencia.

### `prueba.py` completa (con `ALFA_DIST=dist158-buscador`, los paquetes del equipo 1, 4 a la vez, 867 s)

`RESULTADO: con problemas`. Lo arreglado después de esa vuelta: `prueba_158_barco` (la espera de 8 s tras el barco,
arriba). Vuelto a correr solo con el arreglo: `_158_barco` (solo queda el minimapa, 1 de 30), `_158_buscador` 0,
`_158_caso_toxic` 0, `_156_calidad` 0, `_150_carga_entrada` 0 (54,4 MB).

| Lo que falla | De quién | Por qué |
|---|---|---|
| `prueba_158_cima` (Cima → Mojache 7 450 yd = 2,3 × la recta) | tope de la prueba (equipo 7) | lo mejor del mapa a pie mide 7 552 yd: no hay camino de menos de 2 × |
| serie 1.5.0, escenario 9 (`Alfa_Senderos_Kalimdor_Puertas` y 3 franjas «al entrar») | coordinación / equipo 7 | `RUN_TIMERS` corre todo: cuenta como «al entrar» la caminata que la flecha pide tras entrar (la salida, la llegada y el grafo, que es lo que pide el plan). Propuesta arriba («Para el banco») |
| `prueba_158_desvio` a) y c) | equipo 3 / la medida | la distancia junto al camino y el camino rehecho por la salida vieja (óptimo desde ahí) |
| `prueba_158_barco`: minimapa 1 de 30 | equipo 3 | |
| `prueba_149_eta` 1, 2, 3, 6 («≈ 3 min a pie · buscando el camino…») | equipo 3 / equipo 7 | el aviso nuevo del seguidor en el renglón del tiempo; la prueba quita `V.Camino`, pero el seguidor ya pide con `V.PedirCamino` y sin relojes la búsqueda sigue en «buscando». Que la prueba quite también `V.PedirCamino` (o espere el aviso) |
| `prueba_150_senderos` 1 («el primer punto del camino está en la línea recta») | equipo 7 | el camino es bueno (pasa por la puerta de la muralla, largo dentro de 1,05-1,6 ×) y la flecha apunta a su primer punto, que va a 5° de la recta (82 yd hacia el camino de tierra); la revisión pide más de 8,6°. Con la 1.5.7 no llegaba a este punto (fallaba antes) |
| `prueba_150_senderos` 5b, `prueba_151_navegacion` 11, `prueba_155_seguir`, `prueba_155_viajes` 3 | ya no aplican | ver «Pruebas viejas de navegación» |
| `prueba_149_viaje` («un camino tardó 17 ms») | ver arriba | sin reloj fino; la carga del paquete de puertas en ese tick |
| `prueba_150_carga_entrada` («un pedazo de 9 ms, tope 8») | la máquina ocupada | solo con 4 escenas a la vez; sola pasa (dos vueltas) |
| `prueba_140_control` (frases de Lya 2,12 ms), `prueba_156_datos` (la lista de la Enciclopedia en 54 cuadros) | no son del buscador | tiempos con 4 escenas a la vez |
| `prueba_145_ux` 24, `prueba_156_ruido` H1, NOTAS (`Novedades.lua`, `LoNuevo.lua`), LEGAL (`CREDITOS.md`), MAPA (`docs/MAPA.md` atrasado), GUIAS (aviso: `guias_caminos.json` medido con otro terreno) | coordinación | archivos que el BRIEF deja a la coordinación; `guias_caminos.py` hay que correrlo con los paquetes finales del equipo 1 |
