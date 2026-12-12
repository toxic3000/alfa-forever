# 1.7.2, tanda 3, equipo mapa: puntos 31 y 32

## 31. «Zonas sin descubrir: Reveladas» revela de verdad

**Antes:** el ajuste solo enseñaba lo que ya había pisado alguno de tus personajes. En la cuenta de Toxic, 179 piezas de
572 (31 %), en 23 mapas de 45. Lo demás seguía tapado aunque dijera «Reveladas».

**Ahora:** 572 de 572, en los 45 mapas que el juego tapa, con las zonas nuevas de Forever (2482, 2548, 2652 y la Isla
Zephras, 2521). El valor de fábrica no cambia («con otro tono»).

| | antes (1.7.1) | ahora |
|---|---|---|
| piezas que se pueden enseñar | 179 de 572 | **572 de 572** |
| archivos que salían deformes | 433 de 972 (45 %) | **0** |
| texturas en un cuadro al abrir la M (la zona más grande, 47) | 47, todas de un jalón | **13** (4 cuadros) |
| ... en combate | 47 | **7** |
| volver a abrir el mismo mapa | las pone todas otra vez | **0** |
| lo que pesa en tu archivo guardado | 10 KB con lo de hoy, 33 KB con todo | **0** |
| mapa de Alfa, estilo clásico: texturas por cuadro | 39 | 39 (igual) |
| milisegundos de Lua del peor cuadro (banco) | M 1 ms · Alfa 22 ms | M 1 a 2 ms · Alfa 23 ms (igual) |

«Antes» se midió con una cuenta que ya hubiera pisado todo. La medida: `tools/banco/analisis172_revelar.lua`.

- **De dónde sale:** `tools/revelar.py` lee tres tablas del juego instalado (`UiMapXMapArt`, `WorldMapOverlay`,
  `WorldMapOverlayTile`) y escribe `src/Alfa_Mundo/RevelarDatos.lua`: 15 KB, solo números (número de archivo, tamaño y
  lugar). `--revisar` lo compara con el juego instalado; `--cuenta RUTA`, con lo que aprendió una cuenta.
- **Comprobado con el juego:** de las 179 piezas que aprendió la cuenta de Toxic, **179 son iguales** (tamaño, lugar y cada
  archivo) y 0 distintas.
- **Un error de antes, arreglado:** Alfa suponía que cada archivo mide 256, y los de la orilla miden 32, 64 o 128. Casi la
  mitad salía estirada y cortada: Tuercespina se veía rota en el mapa M y en el estilo clásico. Comprobado con los 972
  archivos y dibujando tres zonas fuera del juego con el recorte de antes y el de ahora.
- **Lo tuyo va encima:** la pieza que te falta se pone debajo de lo que ya exploraste. Cada pieza trae un trozo de sus
  vecinas, y con otro tono se comía la orilla de lo conocido.
- **Se lee un mapa a la vez** y solo al hacer falta; lo que nadie enseña se suelta.
- **Si el juego cambia:** cada mapa guarda el número de su arte; si el juego ya usa otro (`C_Map.GetMapArtID`), esa lista no
  se usa y ese mapa vuelve a lo aprendido. Nunca se pinta lo viejo.
- **Lo aprendido por cuenta:** lo que ya viene en la lista se borra solo de tu archivo, 20 s después de entrar, una zona por
  cuadro y nunca en combate. No lleva número de migración: se puede correr mil veces. Se queda la parte que aprende, pero
  solo para lo que la lista no trae (una pieza que el juego agregue después), y recorre todas las zonas solo si el juego
  instalado no es la versión de la lista.

**Lo que cambia sin haberlo pedido, porque ahora Alfa sabe cuánto es todo:**

- «Modo explorador» (página Mundo) cuenta todas las zonas de tu continente y ya puede decir «¡Explorada completa!».
- La capa «Por descubrir», prendida de fábrica, marca todos los rincones que faltan de tu zona, no solo los que pisó otro
  personaje. En una zona sin pisar son 13 marcas en promedio y 26 como mucho. Si a Toxic le parecen muchas, se apaga en Capas.

**Prueba:** `tools/banco/prueba_172_revelar.lua` (9 pasos). Falla con HEAD.

## 32. Qué cambió en el juego desde que se midieron los mapas

Instalado: **1.60.1.71346** (`.build.info`). Los mapas se midieron en la 71139. No queda ninguna copia de la versión vieja en
el disco, así que se comparó lo que Alfa ya traía contra lo mismo sacado hoy, fuera de `src/`.

**Resultado: 0 diferencias sin revisar.** Una ya entró hoy y una queda por decidir.

| qué | comparado | diferencias |
|---|---|---|
| Marcos de cada mapa (`tools/mapas.json`) | 59 de 59 contra su tabla | 0 |
| Vuelos, naves, portales, posadas, elevadores, caminos (`src/Alfa_Viajes`) | los 8 archivos, vueltos a armar en memoria | 0 |
| Líneas de historia (`Historia.lua`) | regenerado hoy por el coordinador con la 71346 | 0 |
| Encuentros de mazmorra | regenerado hoy por el coordinador | **4 nuevos** (3758 a 3761), ya dentro de `Mazmorras.lua` |
| Mosaicos del minimapa | 1724 de 1724: número de archivo e imagen | 0 |
| Terreno del mapa a pie | Zephras entera (72), 250 de 736 del Este y 250 de 988 de Kalimdor, al azar | 0 en el suelo |
| Modelos del mapa a pie | 5360 de 5360 | 0 cambiados, **99 que faltaban** |
| Rejilla de zonas | los 56 191 puntos con zona contra el área del terreno | 94.7 % y 92.8 % iguales; lo demás, repartido en las fronteras. No hay versión vieja con qué comparar la tabla que usa el juego |

**Lo que queda por decidir: volver a armar los Senderos.** No es un cambio del parche. Cuando se armaron (2/12), el juego
todavía no había bajado 99 modelos, y Alfa los guardó como «sin forma». Son objetos con los que chocas, casi todos chicos
(el de en medio mide 2 x 3 yardas; el más grande, 101 x 24). Están puestos 6444 veces, en 488 de 1796 pedazos (27 %). Hoy la flecha puede
cruzarlos. Los 92 pedazos que salieron distintos traen alguno de los 99, y con los modelos de antes los 92 salen iguales.

- El porqué ya está arreglado en `tools/senderos_modelos.py`: lo «sin forma» se vuelve a leer en cada corrida.
- Para rehacerlo: `python -I tools/senderos.py extraer 0 1 2991 --rehacer`, luego `unir` y `empacar`, las bajadas de un
  solo sentido (`tools/senderos_saltos.py`, `docs/notas-1.5.10/resumen.md`), `senderos_revisar.py --comparar` y al final
  `cliente.py aceptar terreno`. Cuenta una hora, más o menos: solo `empacar` son unos 15 minutos por continente. No lo corrí:
  `src/Alfa_Senderos_*` lo decide el coordinador.

**Correcciones en vivo.** El juego corrige sus tablas en vivo y `tools/casc.py` no lo ve. Revisadas las que tocan lo
nuestro: 581 filas que ya estaban en la tabla con los mismos números (0 cambios) y 34 nuevas. De las nuevas, 15 son áreas y
19 son encuentros de tres instancias que las tablas todavía no listan: mapa 2981 (13), 3052 (5) y 2970 (1). Alfa no trae la
lista de jefes de esas tres; los aprende al jugar. No hice nada con ellas: las tablas las traerán en su momento.

**Para la próxima:** `tools/cliente.py` (firma en `tools/cliente.json`, 36 KB, en git). En 8 segundos dice qué tabla, pedazo
o mosaico cambió y qué herramienta hay que correr. Comprobado con cambios de mentira en una tabla, un marco, el suelo, un
objeto y un mosaico: los cinco los encontró. `--revisar` sale con 1 si hay algo sin revisar, y con 0 si no hay juego
instalado.

## Archivos

- Nuevos: `tools/revelar.py`, `tools/cliente.py`, `tools/cliente.json`, `src/Alfa_Mundo/RevelarDatos.lua`,
  `tools/banco/prueba_172_revelar.lua`, `tools/banco/analisis172_revelar.lua`.
- Cambiados: `src/Alfa_Mundo/` `Exploracion.lua`, `InfoMapa.lua`, `Lienzo.lua`, `Descubrir.lua`, `Alfa_Mundo.toc`;
  `tools/casc.py` (tres tablas en su lista).
- Fuera del encargo: `tools/senderos_modelos.py` (arriba) y tres pruebas viejas que ponen piezas de mentira y ahora apagan la
  lista del juego en su paso (`prueba_129_lya.lua`, `prueba_130_lya.lua`, `prueba_150_mundo.lua`).
- Sin textos nuevos: los del ajuste ya decían lo que ahora hace. Sin ajustes nuevos.

## No hecho

- Meter `revelar.py --revisar` y `cliente.py --revisar` en `tools/prueba.py`: no me tocaba ese archivo. Conviene.
- La Isla Zephras sale revelada en el mapa M, pero el mapa de Alfa no la lista como zona (no es hija de un continente). Ya
  era así.

## Qué mirar en el juego

1. Tecla M, una zona donde nunca hayas estado (Tuercespina, Azshara, o una de las nuevas): se ve entera, en tono frío, sin
   pedazos estirados.
2. En una zona a medias: lo tuyo con su color, encima de lo frío.
3. Ajustes del mapa, «Cómo se ven las zonas sin descubrir»: «Ocultas» la vuelve a tapar; «Reveladas», sin tono.
4. Al descubrir un rincón con el mapa abierto, esa pieza toma su color.
5. La capa «Por descubrir»: si son demasiadas marcas.
