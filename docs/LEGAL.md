# Alfa y lo legal (revisión del 27/11/2026, versión 1.4.2)

Pedido de Toxic: «no quiero que nos pase lo de Mastercraft (lo retiraron porque Wowhead le pidió quitar los datos que había tomado de su sitio); hay que blindarnos: si algo de otro addon nos puede meter en problemas, quitarlo; todo nuestro código, limpio y propio».

## En corto

- **Alfa cumple.** Todo lo de terceros que usa está permitido por su licencia, lleva su crédito en «Acerca de» > Créditos y licencias, y su aviso de licencia viaja dentro de su carpeta. `tools/prueba.py` falla si un aviso deja de viajar (`tools/legal.py`).
- **Lo propio es propio.** Los módulos de `src/` y la interfaz de `motor/` son código de Alfa. Los nombres de otros addons que aparecen en el código son solo para **detectarlos** y no chocar con ellos (Diagnóstico, «usar la flecha de TomTom», «otro medidor»): eso no es copiar.
- **Nada de datos de sitios web** de terceros en lo que hace Alfa (ni Wowhead ni otros). Lo que Alfa sabe sale del juego, del motor (con sus fuentes acreditadas) o de lo que el jugador ve.

## Lo de terceros, uno por uno

| Qué | De quién / licencia | Qué usa Alfa | Riesgo | Qué hacer |
|---|---|---|---|---|
| **Polestar** (el motor) | The Polestar authors, **GPL-3.0** | El motor de guías, flecha, navegación y datos, renombrado y parcheado (`tools/parches.py`). | Ninguno mientras cumplamos la GPL: Alfa es GPL-3.0, da crédito y su código es público en GitHub. | Mantener: la GPL **obliga** a dar el crédito, no es opcional. No se puede «quitar» sin rehacer el motor. |
| Datos de misiones/PNJ/objetos que trae Polestar (QuestieDB, pfQuest, CMaNGOS, VMaNGOS, ForeverTDB, Factoruide, EG Link, tablas del cliente) | Ver cada `LICENSE-DATA.txt` | Solo **hechos** (ids, niveles, posiciones), nunca textos ni imágenes. | Bajo. QuestieDB no tiene licencia de datos publicada, pero Polestar los usa **con el acuerdo de sus mantenedores** y con crédito, y los quita si lo piden (`forge data build --no-questie`). | Si los mantenedores de Questie pidieran quitarlos: pasar a los paquetes de datos de un Polestar más nuevo (su base abierta `forever-db`, GPL-3.0 + CC BY 4.0) o reconstruir sin ellos. Ver «Si alguien pide algo». |
| **Shortest Path Forever** | Cillian Berragan, GPL-3.0-or-later (con su permiso a Polestar) | La navegación (vía el motor). | Ninguno. | Mantener el crédito. |
| **pfQuest** | shagu, MIT | Datos de misiones/PNJ/objetos (vía el motor). | Ninguno. | Mantener el crédito. |
| **GatherLite** | Wuild, MIT | La base de nodos de recolección (`Alfa_Recoleccion`, `LICENSE-GatherLite.txt`). | Ninguno (MIT: copiar y modificar con el aviso). | Mantener el aviso. |
| **OpenMap** | OpenMap contributors, MIT | Ideas y lógica del mapa continuo, reescritas con código propio; las máscaras de territorio y de ciudades (`vendor/Alfa_Mundo`, `LICENSE-OpenMap.txt`). | Muy bajo. Las máscaras son formas trazadas (sin color) sobre mapas de Blizzard; el arte del mapa es de Blizzard y Alfa no lo copia (lo pinta el cliente). | Mantener. Si alguna vez se quisiera cero dudas: Mundo funciona sin las máscaras (usa el arte del juego), solo pierde detalle fino. |
| **TerrainWorldMap** | Dramacydal, MIT | La tabla de mosaicos del terreno (números, no imágenes): `src/Alfa_Mundo/TerrenoDatos.lua`, con su aviso `LICENSE-TerrainWorldMap.txt` y `VENDOR.md`. Las imágenes son los mosaicos del minimapa del propio cliente, por su fileID. | Ninguno (MIT: copiar con el aviso). | Mantener el aviso y la línea en «Créditos y licencias» (`tools/legal.py` los pide mientras viaje el aviso; huella en `tools/huellas.json`; `tools/terreno.py` revisa la tabla). |
| Letras Inter, Fira Sans, Open Sans | SIL OFL 1.1 | Las letras de Alfa. | Ninguno. | Mantener sus `*-OFL.txt`. |
| ForeverLevelingBiS | Thunder, MIT | Datos de equipo (vía el motor). | Ninguno. | Mantener el crédito. |
| Arte de Blizzard | Blizzard | Íconos del juego **por su ruta** (`Interface\Icons\...`): los dibuja el cliente del jugador; Alfa no los copia. | Ninguno (así funcionan todos los addons). | No extraer ni empaquetar arte del juego. |
| Mastercraft | — | **Nada.** La ficha de la 1.4.2 tomó solo la idea de juntar todo de un personaje en una vista; diseño, código y datos son de Alfa. | Ninguno. | Sin crédito: no se copió nada (y nombrarlo no conviene mientras su autor resuelve lo suyo). |

## Reglas para lo que venga

1. **Ideas sí, copias no.** Se puede tomar la idea de una función de otro addon; el código, el arte y los textos se hacen desde cero.
2. **Código ajeno solo con licencia libre** (MIT, BSD, GPL compatible) y **siempre** con su aviso en la carpeta y su línea en Créditos. Nada de addons «todos los derechos reservados» ni sin licencia.
3. **Ningún dato sacado de sitios web** (Wowhead y similares), aunque sea público. Solo el juego, el motor y fuentes con licencia.
4. **Nada de arte del juego empaquetado**: los íconos y mapas se piden al cliente por su ruta.
5. Los nombres de otros addons solo para detectarlos y convivir con ellos.
6. Antes de publicar: `python -I tools/prueba.py` revisa que cada aviso de licencia siga en el paquete (`tools/legal.py`).

## Si alguien pide algo

Contestar con calma y rápido, y quitar lo que pidan aunque creamos tener razón: no vale la pena el pleito.
- **Questie** pide sus datos fuera: pasar a los datos de un Polestar más nuevo o reconstruidos sin Questie; mientras tanto, avisar en Discord.
- **OpenMap** u otro autor pide su crédito de otra forma o retirar algo: hacerlo en la siguiente versión.
- **Blizzard**: Alfa sigue sus reglas de addons (`docs/REGLAS-BLIZZARD.md`): nada de donaciones ni anuncios dentro del juego, nada automático que juegue por ti.

## Bases de servidores (desde la 1.4.6)
- **VMaNGOS** (GPL-2.0 o posterior) y **CMaNGOS Classic-DB** (GPL-3.0), bajadas con `tools/fuentes.py` (firmas en `tools/fuentes.json`). Se toman solo ids, coordenadas y relaciones; ningún texto de Blizzard. Cuando sus datos viajen en Alfa: su crédito en «Créditos y licencias» y en `CREDITOS.md`, y el `LICENSE.md` de CMaNGOS junto al paquete de datos.
- **Del juego instalado** (desde la 1.5.6/1.5.7), leído con `tools/casc.py` en la PC de quien construye: las líneas de historia de Forever (`Historia.lua`) y los números de encuentro de cada mazmorra (`encuentros_juego`, de la tabla `DungeonEncounter`: solo id, mapa, dificultad, orden y una marca). Solo números; ningún texto, imagen ni modelo del juego viaja en Alfa. Desde la 1.7.9, también los 13 números de encuentro de La Cima Hyjal (mapa 2981, en orden), de las correcciones en vivo que el propio juego guarda en la PC (`Cache/ADB`, tabla `DungeonEncounter`); escritos en `Alfa_Mazmorras/Datos.lua`, sin el nombre de ningún jefe.
- **Consejos por jefe de la 1.9.6** (Zul'Farrak, Maraudon y el Templo Sumergido, `Alfa_Mazmorras_Consejos`): el texto es propio; qué hace cada jefe sale de VMaNGOS y CMaNGOS. Viajan los números de sus habilidades (`hz`), ningún nombre ni descripción. `tools/consejos_fuente.py` los revisa contra las dos bases.

## Sin Polestar en el armado (1.5.0, oleada 3)

`python -I tools/build.py --sin-polestar` arma Alfa sin ningún archivo de `upstream/` ni parche: el addon `Alfa` sale solo de `motor/Alfa` (su `.toc` propio) y los datos, de VMaNGOS y CMaNGOS (`src/Alfa_Datos*`, `Alfa_Viajes`, `Alfa_Guias*`, `Alfa_Recoleccion_Nodos`). Así queda cada tercero:

| Qué | ¿Viaja sin Polestar? | Crédito |
|---|---|---|
| **Polestar** (GPL-3.0) | No (oleada 3: `DERIVADOS_POLESTAR` vacía, `tools/parecido.py` sin tramos de 8 líneas ni funciones iguales). Antes: mientras quedara algo que viniera de él: `tools/legal.py`, `DERIVADOS_POLESTAR` (partes de la flecha `Nav/Arrow.lua` y archivos de `motor/` que reescriben uno suyo). El orden de talentos de los builds ya es de Alfa (agente F, `tools/talentos.py`, datos de VMaNGOS). | La historia, siempre (obligatoria en `tools/legal.py`, `HISTORIA_POLESTAR`): «Alfa nació en 2026 sobre Polestar (GPL-3.0, The Polestar authors). Desde la 1.5.0 todo el código, los datos y el arte de Alfa son propios; gracias a Polestar por el punto de partida.» `Alfa/LICENSE` es la GPL-3.0 de Alfa. |
| Datos del motor (QuestieDB, pfQuest, Efficient Games, Factoruide, ForeverLevelingBiS) | No (eran `Alfa_Codex*`, `Alfa_QuestDB`, `Alfa_ItemDB`, `Alfa_Guides*`). | Se quita. |
| **Shortest Path Forever** (GPL-3.0-or-later) | No (era `Alfa_Nav*`; la navegación es `motor/Alfa/Viaje` con datos de VMaNGOS/CMaNGOS). | «Inspirado en». |
| **pfQuest** (MIT) | No. | «Inspirado en». |
| **GatherLite** (MIT) | No (la base de nodos es propia desde la 1.5.0). | Se quita. |
| **TerrainWorldMap** (MIT) | Sí, solo su tabla de mosaicos (`Alfa_Mundo/TerrenoDatos.lua`, 2,4 KB de números) con su aviso `LICENSE-TerrainWorldMap.txt`: se quitó en la primera versión de la 1.5.0 y volvió en la misma 1.5.0 con el estilo «terreno» del mapa (pedido de Toxic: el mapa como en la 1.4.6 o mejor). Ningún otro addon hace falta en el juego. | Se queda: «• TerrainWorldMap, de Dramacydal (MIT): la tabla de mosaicos del terreno del mapa.» (`tools/legal.py` lo pide mientras viaje su aviso). |
| **OpenMap** (MIT) | Solo la idea de comparar nombres con apellido y reino en `Alfa_Manada` (código propio), con su aviso `LICENSE-OpenMap.txt`. | Se queda mientras viaje su aviso. |
| Letras Inter, Fira Sans, Open Sans (OFL 1.1) | Sí, ahora desde `motor/Alfa/Media/Fonts` con sus `*-OFL.txt` (huellas en `tools/huellas.json`). | Se queda. |
| Texturas de `Alfa/Media/Map`, `Nav` y `UI` que eran de Polestar | No: las 147 se dibujan de cero con `tools/texturas_alfa.py` (mismos nombres, tamaños y rejillas) y son de Alfa (GPL-3.0, como el resto). Ver «Texturas propias». | Ninguno (dibujo propio). |

`tools/legal.py` sabe cuál build revisa: sin `Alfa_Codex` en el build no pide los avisos de las carpetas del motor, pide el crédito de Polestar solo mientras `DERIVADOS_POLESTAR` no esté vacía y avisa («LEGAL AVISO») si «Créditos y licencias» todavía nombra a un proyecto que ya no viaja sin decir «Inspirado en». Quien reescriba de cero uno de `DERIVADOS_POLESTAR` lo quita de esa lista.

Al actualizar, el instalador y `tools/instalar.py` quitan de AddOns las carpetas de antes (con copia: `respaldos/AddOns-viejas-<fecha>.zip`, o `%LOCALAPPDATA%\AlfaInstalador\respaldos` en el instalador), y en el juego `Alfa_Nucleo/Viejas.lua` apaga la que siga encendida (nunca borra archivos).

## El mapa a pie propio: Senderos (1.5.0)

La flecha camina por `Alfa_Senderos_Este` y `Alfa_Senderos_Kalimdor` (uno por continente, a pedido). Los arma `python -I tools/senderos.py extraer|unir|empacar` desde el **juego instalado en la PC de quien construye**: `tools/casc.py` lee (solo leer) el almacén CASC del cliente de WoW Forever, y `tools/senderos_*.py` sacan del terreno (alturas, huecos, agua y lava) y de los triángulos de colisión de edificios y objetos **dónde se puede pisar**. Lo que viaja son números propios: qué celdas de 8,33 yd se pisan, con cuáles se unen y la altura de los pisos donde hay varios. No viaja ningún archivo del juego (ni texturas, ni modelos, ni terreno) ni nada de otros addons o sitios web: el mapa a pie de la 1.4.6 (Polestar_Nav: Shortest Path Forever y los mapas de Leffe) no se usa ni se copia; en `upstream/` solo sirve para comparar en pruebas locales. Los elevadores (se mueven, no están en el terreno) se unen con su lista de `Alfa_Viajes` (VMaNGOS, GPL-2.0 o posterior): por eso cada paquete lleva `LICENSE-VMaNGOS.txt` (`tools/legal.py` lo pide). Pruebas: `tools/banco/prueba_150_senderos.lua`; calidad contra los caminos de los bots de CMaNGOS: `python -I tools/senderos_revisar.py [0|1] [--comparar]`.

**Las máscaras de costa del mapa (1.5.8).** Igual que Senderos sale del terreno, `python -I tools/bordes.py costa` lee (solo leer, con `tools/casc.py`) los mosaicos del minimapa del **juego instalado en la PC de quien construye** y mide en cada uno dónde hay tierra y dónde mar. Lo que viaja es propio: máscaras de 32 × 32 en blanco con alfa (`src/Alfa_Mundo/Media/Costa/*.tga`, solo «aquí hay mar», ninguna imagen ni pixel de color del juego) y `CostaDatos.lua` (qué mosaico, por su fileID, lleva cuál). El mapa sigue pintando los mosaicos del propio cliente, como antes (TerrainWorldMap, arriba). Nada de otros addons ni de sitios web. Revisión sin el juego: `python -I tools/bordes.py --revisar` (en `tools/prueba.py`).

## Texturas propias (1.5.0, oleada 3)

Hasta la 1.4.9 los glifos, aros, brillos, pines, la flecha (plana, 3D y los dardos), el reloj de arena, las medallas del mapa y las piezas de nueve partes (`shadow`, `veil-soft`) venían de Polestar (`Media/Map`, `Media/Nav`, `Media/UI`). Desde la 1.5.0 son de Alfa:

- `python -I tools/texturas_alfa.py` las dibuja **de cero** en `motor/Alfa/Media/{Map,Nav,UI}` con el lápiz y el trazo de los íconos de Alfa (`tools/iconos.py`) y los transportes de `tools/bandos.py`. Ningún pixel se copia, se calca ni se deriva de `upstream/`: de Polestar solo se tomó el **nombre** y el **tamaño** de cada archivo y lo que el código de Alfa espera de él (tinte, coordenadas, la rejilla de 100 cuadros de `Nav/arrow3d`), para que el código las use igual. El resultado es determinista: `--revisar` falla si un archivo no es el que sale del generador.
- `UI/discord` ya **no** es el logo de Discord (marca registrada): es un glifo neutro de charla (dos globos). El texto junto a él sigue diciendo «Discord».
- `UI/founder-emblem` es la medalla de Hogar con el lobo de la marca de Alfa; `Map/medallion-alfa` conserva la forma y los colores de siempre (disco azul noche con canto de oro), dibujado de nuevo con el degradado y el filo de las medallas de Alfa.
- `tools/legal.py` (punto 7) revisa que cada una esté en `motor/` y en el build y que **ninguna** sea igual, pixel por pixel, a un archivo de Polestar cuando `upstream/` está a mano (un cuadro de un solo color, como `UI/white`, no cuenta). No llevan huella en `tools/huellas.json`: son propias, no de terceros.
- Las que traía `marca/` (`logo`, `emblem`, `band`, `glow` de UI, `wordmark`, `watermark`) ya eran de Alfa (`tools/marca.py`, `tools/interfaz.py`).

**Máscaras de territorio de Mundo (oleada 3):** `src/Alfa_Mundo/Media/Territorios/<zona>.tga` (49) y `Territorios.lua` las arma `tools/territorios.py` solo con `tools/mapas.json` (lo que el juego contesta a `C_Map.GetMapInfoAtPosition` y `C_Map.GetWorldPosFromMapPos` con `/alfa mapas`): blanco con alfa, obra de Alfa; nada de OpenMap (sus `MapFeather*` ya no viajan) ni arte del juego. No llevan huella: no son de terceros.

## Los carteles (1.7.0)

Los carteles de cada versión (`tools/cartel.py`, Discord) y la galería de CurseForge con su mismo estilo (`tools/galeria.py --estilo`) son diseño propio de Alfa: sus colores, su lobo y su marca. La idea de una tarjeta cuadrada con un fondo del juego, un título grande y un globo que señala un botón salió de ver otros anuncios; nada de ellos se copió (ni su imagen, ni sus textos, ni su acomodo).

Qué puede ir en un cartel:

- **Fondo:** solo capturas propias de Toxic en WoW Forever (`WoWScrnShot_*` de su carpeta `Screenshots`), recortadas y oscurecidas en `marca/fondos/`. `marca/fondos/fondos.json` dice de qué captura y de qué recorte sale cada una y cuándo se revisó a mano que no se vea ningún nombre de jugador, reino, hermandad, chat ni dato personal. Nada de arte oficial, ilustraciones, logos de Blizzard ni texturas sacadas del juego.
- **Ventanas de Alfa:** pintadas por el banco de pruebas (`tools/banco/render.py`), que solo dibuja las texturas propias del addon; lo que es arte del juego (íconos de objetos, modelos) sale como una ficha sobria o no sale.
- **Letra del título:** Cormorant Garamond, «Copyright 2015 The Cormorant Project Authors (github.com/CatharsisFonts/Cormorant)», SIL Open Font License 1.1, con su licencia en `marca/letras/CormorantGaramond-OFL.txt` (versión 3.303, tomada de una copia con su OFL que ya estaba en esta computadora, sin bajar nada). Las demás letras son las de Alfa (Inter, OFL). Ni la letra ni los fondos viajan en el addon (`tools/build.py` los salta).
- **Marca:** World of Warcraft y Blizzard Entertainment son marcas de Blizzard Entertainment, Inc. en Estados Unidos y otros países. En los carteles solo se dice «para WoW Forever», para decir dónde funciona Alfa; Alfa es un addon independiente y no está afiliado a Blizzard ni tiene su respaldo.

`tools/legal.py` (punto 8) revisa todo esto: cada letra con su licencia y su crédito aquí, cada fondo con su captura de origen y su revisión, y que nada de `marca/letras` ni `marca/fondos` viaje en el paquete. Si alguien agrega un fondo: recortarlo sin interfaz, revisarlo a tamaño real y anotarlo en `fondos.json`.
