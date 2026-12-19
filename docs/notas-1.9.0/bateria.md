# La batería completa de la 1.9.0

Escrita por `tools/bateria.py` el 19/12/2026 a las 15:12. Es la completa.

## En una frase

Se probaron **5 928 casos** de 10 baterías (24 escenas distintas) en 23 minutos, y **5 fallaron** (abajo, por módulo y por versión).

Hubo **6 parpadeos de tiempo**: una escena que mide milisegundos falló una vez por lo que la PC hacía en ese momento y pasó al repetirla (no cuentan como falla; si siempre pasaran del tope, sí).

Un «caso» es una cosa que se probó de verdad: una partida al azar con la flecha, un destino, una misión, una cuenta vieja, un ajuste, un objeto en el banco, un día de juego. Una falla se cuenta por cada mensaje de error distinto de una escena.

## Qué se probó y cuántas veces

| Batería | Versión | Qué prueba | Casos | Corridas | Tiempo | Fallas |
|---|---|---|---:|---:|---:|---:|
| flecha | 1.8.2 | La flecha, partidas al azar (misiones, zonas, barcos, vuelos, /reload, peleas) | 150 partidas | 3 | 551 s | 0 |
| nunca | 1.8.3 | Lo que nunca debe pasar (las reglas de nunca.lua, probadas con cosas puestas a propósito) | 12 reglas | 2 | 8 s | 0 |
| lenta | 1.8.4 | La PC lenta (todo cuesta el doble, luego el triple) y el tope de milisegundos por página | 128 sesiones | 7 | 83 s | 3 |
| misiones | 1.8.5 | 100 misiones de Forever al azar y el registro lleno | 525 misiones | 6 | 111 s | 0 |
| ciudades | 1.8.6 | La flecha en las ciudades y 500 destinos por continente | 3532 destinos | 7 | 896 s | 0 |
| bolsas | 1.8.7 | Bolsas llenas, banco con 200 objetos, subasta con 200 y el correo que vence | 700 objetos | 5 | 38 s | 0 |
| grupo | 1.8.8 | El grupo de 5, las tiradas del botín (60 al azar) y una mazmorra entera con secretos | 347 casos | 9 | 56 s | 0 |
| cuentas | 1.8.9 | 16 cuentas viejas (de la 1.4.6 a hoy) que entran y juegan, y 513 ajustes de ida y vuelta | 529 cuentas y ajustes | 2 | 1353 s | 0 |
| dia | 1.9.0 | La corrida larga: un día de juego con todo prendido (4 días, un /reload, 2 días más) | 4 días | 3 | 426 s | 2 |
| motor | 1.9.0 | Lo que casi ninguna escena nombraba (el motor: avisos de misiones, tarjeta de raros, reemplazos) | 1 escenas | 1 | 3 s | 0 |

Los segundos suman el trabajo de cada corrida (corren varias a la vez, así que el total real es menor).

### Lo que falló

- **lenta**: PC x2: ERROR x1 1.8.4 una sesión en una PC lenta: entrar: un cuadro costó 113 ms (tope 110): PLAYER_LOGIN(62)+PLAYER_ENTERING_WORLD(16)
- **lenta**: PC x3: ERROR x1 1.8.4 una sesión en una PC lenta: entrar: un cuadro costó 175 ms (tope 165): PLAYER_LOGIN(93)+PLAYER_ENTERING_WORLD(24)
- **lenta**: 32 páginas, dos aperturas: ERROR x1 1.8.4 cada página en una PC lenta: la página «rutas» tardó 42 ms en un cuadro al abrirse (tope 40, PC x2): Select rutas(16)
- **dia**: 4 + 2 días: ERROR x1 1.9.0 la corrida larga: un día con todo prendido: 1 avisos se repiten más de 3 veces sin que los pidas (AVISO REPETIDO arriba; si es a propósito, «-- banco: AVISOS_REPETIDOS=ok» en la cabecer
- **dia**: secretos al azar: ERROR x1 1.9.0 la corrida larga: un día con todo prendido: 1 avisos se repiten más de 3 veces sin que los pidas (AVISO REPETIDO arriba; si es a propósito, «-- banco: AVISOS_REPETIDOS=ok» en la cabecer

## Errores de esta corrida, por módulo

| Módulo | Fallas |
|---|---:|
| Alfa_Nucleo | 5 |

## Errores por versión: qué tanto volumen de bugs

Cada versión de la 1.8.2 a la 1.9.0 sumó baterías. Esto es lo que esas baterías encontraron de verdad (sacado de las notas de cada versión, `tools/bateria_versiones.json`) y cómo les va hoy.

| Versión | Baterías nuevas | Fallos reales que encontró | Arreglados | Anotados sin arreglar | Hoy (esta corrida) |
|---|---|---:|---:|---:|---|
| 1.8.2 | 40 partidas al azar con la flecha | 2 | 2 | 0 | 150 partidas, 0 fallas |
| 1.8.3 | lo que nunca debe pasar (10 reglas en todas las escenas), errores escondidos, tablero de cobertura | 3 | 2 | 1 | 12 reglas, 0 fallas |
| 1.8.4 | la PC lenta (todo cuesta el doble) y un tope de milisegundos por página | 2 | 1 | 1 | 128 sesiones, 3 fallas |
| 1.8.5 | 100 misiones de Forever al azar, el registro lleno, los cuadros en 10 idiomas | 0 | 0 | 0 | 525 misiones, 0 fallas |
| 1.8.6 | la flecha en las ciudades y 500 destinos al azar por continente | 1 | 0 | 1 | 3532 destinos, 0 fallas |
| 1.8.7 | bolsas llenas, banco y subasta con 200 objetos, el correo que vence | 2 | 2 | 0 | 700 objetos, 0 fallas |
| 1.8.8 | una mazmorra entera con secretos, el grupo de 5 y las tiradas | 0 | 0 | 0 | 347 casos, 0 fallas |
| 1.8.9 | 16 cuentas por versión y 513 ajustes de ida y vuelta | 3 | 3 | 0 | 529 cuentas y ajustes, 0 fallas |
| 1.9.0 | la corrida larga, las combinaciones, la regla de colores y el motor casi sin escenas | 2 | 0 | 2 | 5 días, 2 fallas |
| **Total** | | **15** | **10** | **5** | |

Lo que se ve: casi todo lo real salió de las primeras corridas de una batería nueva (una vez arreglado, no vuelve), y lo que queda sin arreglar es poco y está anotado. No es una corriente de errores nuevos: crecen las pruebas, no los fallos.

### Cada hallazgo

- **1.8.2** (motor/Viaje): La flecha de una misión de Forever se perdía al cambiar de zona o tras un /reload (la meta desaparecía) — arreglado.
- **1.8.2** (motor/Viaje): La flecha volvía a buscar el camino sin que te movieras, y a veces «pedía buscar y no buscaba nada» — arreglado.
- **1.8.3** (Alfa_Inicio): El aviso «Ya puedes aprender a montar» no decía dónde verlo — arreglado.
- **1.8.3** (Alfa_Nucleo): Una clave de «avisos que aprenden» quedaba con una «é» cortada y rompía lo guardado en 6 escenas — arreglado.
- **1.8.3** (Alfa_Nucleo): 8 avisos importantes viejos salen sin botón ni «dónde» (Te atacan, Misión de escolta, Misión con tiempo, Saca del banco...); la regla solo falla con uno nuevo — anotado, sin arreglar.
- **1.8.4** (Alfa_Nucleo): Una pantalla de carga con la PC lenta daba un cuadro de 136 ms (la recogida de basura iba de un jalón) — arreglado.
- **1.8.4** (Alfa_Builds): Talentos (66 ms) e Inicio (44 ms) pasan del tope de 40 ms por página al abrirse; sus topes quedaron anotados — anotado, sin arreglar.
- **1.8.6** (motor/Viaje): 10 destinos de 1 000 sin camino a pie: el bolsillo de Piedramar (Pantano de las Penas) queda encerrado en los datos del mapa — anotado, sin arreglar.
- **1.8.7** (Alfa_Comercio): La subasta se quedaba en 120 de tus 200 subastas (faltaban 80 en «Tus subastas» y en el valor) — arreglado.
- **1.8.7** (Alfa_Bolsas): Un saqueo (40 cambios en 2 s) repetía el análisis de las bolsas 40 veces (el cuadro más largo bajó de 135 a 67 ms) — arreglado.
- **1.8.9** (Alfa_Rutas): «Horarios de barcos» y «Misiones de tu grupo en el mapa» no se guardaban: al volver a entrar la capa del mapa los volvía a encender — arreglado.
- **1.8.9** (motor/UI): «Restablecer todos los ajustes» no regresaba los que hoy no aplican a tu personaje — arreglado.
- **1.8.9** (Alfa_Comodidades): «Restablecer todos» dejaba un error de Lua al repintar las barras de acción — arreglado.
- **1.9.0** (motor/Viaje): En el Este, un camino a pie de 121 yd que sale en sentido contrario al destino (acaba a 906 yd de un destino que está a 867): el caminante llega a su final y se queda. Semilla 7 de las caminatas, el mismo bolsillo del mapa a pie de Piedramar; la prueba lo cuenta aparte (hasta uno de cada 14) y queda apuntado para el mapa de senderos — anotado, sin arreglar.
- **1.9.0** (Alfa_Nucleo): Con la letra grande, el ruso deja 36 textos cortados o fuera de su caja en 7 páginas (Lya, Mis oficios, Curación, Acerca de, guía...): «Сказанные фразы», «Наборы», «Профессии и золото»; el alemán y el español salen limpios — anotado, sin arreglar.

## Cuánto cubre cada módulo

Dos números por módulo: cuántas escenas lo nombran (todas, las ~900) y, de las escenas de la batería, qué parte de sus líneas corrió de verdad. El segundo es aproximado (las líneas «con código» se estiman leyendo el archivo; los paquetes de datos no cuentan).

| Módulo | Escenas que lo nombran | Líneas con código | Corrieron | % |
|---|---:|---:|---:|---:|
| motor/Rares | 2 | 468 | 40 | 8 |
| motor/Quests | 0 | 420 | 116 | 27 |
| Alfa_Comercio | 91 | 8671 | 2489 | 28 |
| Alfa_Rutas | 183 | 34714 | 10366 | 29 |
| Alfa_Builds | 40 | 7341 | 2362 | 32 |
| motor/UI | 78 | 4610 | 1513 | 32 |
| motor/Nav | 54 | 2742 | 931 | 33 |
| Alfa_Inicio | 72 | 7606 | 2655 | 34 |
| Alfa_Bolsas | 93 | 9198 | 3230 | 35 |
| Alfa_Manada | 83 | 13209 | 4682 | 35 |
| Alfa_Recoleccion | 38 | 4950 | 1799 | 36 |
| motor/Viaje | 148 | 7659 | 3135 | 40 |
| Alfa_Combate | 38 | 6326 | 2674 | 42 |
| Alfa_Enciclopedia | 67 | 9151 | 3906 | 42 |
| Alfa_Bienvenida | 133 | 11376 | 4857 | 42 |
| Alfa_Comodidades | 59 | 10827 | 4765 | 44 |
| Alfa_Curacion | 35 | 5276 | 2361 | 44 |
| Alfa_Pesca | 37 | 7080 | 3209 | 45 |
| Alfa_Mundo | 92 | 14978 | 7179 | 47 |
| Alfa_Mazmorras | 87 | 13447 | 6460 | 48 |
| Alfa_Nucleo | 660 | 28258 | 15120 | 53 |
| Alfa_Lya | 96 | 10045 | 5742 | 57 |
| motor/Base | 74 | 1813 | 1087 | 59 |
| motor/Maps | 11 | 152 | 92 | 60 |
| motor/Core | 0 | 84 | 51 | 60 |
| Alfa_Vista | 8 | 1299 | 1047 | 80 |
| motor/Interfaz | 0 | - | - | - |

Total: 91 868 de 222 648 líneas (41 %) corrieron al menos una vez en las 3 escenas medidas.
Los módulos con más archivos que ni una línea corrió: Alfa_Recoleccion_Nodos (1).

**37 archivos** de 18 módulos no los nombra ninguna escena (`tools/cobertura.py`, «Archivos que ninguna escena nombra»). Los más: Alfa_Rutas (5), Alfa_Bienvenida (4), Alfa_Nucleo (4), Alfa_Pesca (4), Alfa_Lya (3).

## Lo que no se puede probar en el banco

Esto solo se ve jugando; está en `docs/notas-1.9.0/pruebas-juego.md` (la lista corta, en orden) y dentro del juego en `/alfa confirmar`.

- **Lo que el juego de verdad responde.** los textos exactos de Forever (`ERR_QUEST_LOG_FULL`, los avisos de tirada), si da `UnitGroupRolesAssigned` con papeles, el tope real de subastas, `GetTimeAllowed`, lo que es secreto y cuándo. El banco imita lo que sabemos; si Forever lo da distinto, solo se ve jugando.
- **Los milisegundos de tu PC.** el banco mide con un reloj de trabajo (cuenta lo que Alfa hace, no lo que tu PC tarda). Los topes pillan lo que se desboca, no el tirón fino: eso es `/alfa rendimiento` en tu juego.
- **Cómo se ve.** el banco sabe si un texto se corta o se sale de su caja, pero no si algo es feo, confuso o tapa lo que no debe. Las capturas de `tools/banco/shot-*.png` hay que mirarlas.
- **Los datos de los lugares.** que un punto del mapa esté donde debe, que un bolsillo del mapa a pie tenga camino de verdad o que la puerta de un elevador sea la correcta se comprueba contra los datos que tenemos, no contra el mundo.
- **Lo que dependen de otras personas.** un grupo con Alfa de verdad, las respuestas de la manada, la subasta con otros vendedores y un buscador de grupo que responda.
- **Las pantallas de carga y las mazmorras reales.** el banco simula la carga y la mazmorra con secretos (`FIEL_MAZMORRA`), pero no el orden exacto en que el juego manda cada evento ni los cuadros que se pierden.
- **Horas de juego.** una sesión de cuatro horas con la memoria creciendo: el banco juega «días» de minutos, no tardes. `/alfa rendimiento` dice lo que pasó de verdad.
