# 1.5.8 — Equipo 5, «destinos»: que la flecha vaya al lugar correcto

Build: `dist158-destinos`. Dueño de `src/Alfa_Rutas/MotorPasos.lua`, `tools/datos.py`,
`src/Alfa_Nucleo/DatosPropios.lua`, `src/Alfa_Datos*` (generados), `tools/mapas.py`/`tools/mapas.json`.
Toque fino: `src/Alfa_Rutas/MotorFlecha.lua`, `Datos.lua`, `CercaBuscar.lua` (solo la altura del destino),
`tools/banco/prueba_150_jugador.lua` (el bando), `src/Alfa_Nucleo/Textos.lua` (bloque `-- 1.5.8 (destinos)`),
`tools/prueba_datos.py` no se tocó (sus 73 casos siguen pasando).

## Contrato (lo escribí primero; los demás equipos pueden contar con esto)

**Para el equipo 2 (buscador) y el 3 (seguidor): la altura del destino.**

- El paquete (`src/Alfa_Datos`, mismo ESQUEMA 5, sin formato nuevo) trae la altura de los lugares de un continente
  que **no están sobre el terreno** (calles de Ventormenta sobre el suelo escondido, Entrañas y Forjaz bajo tierra,
  pisos, puentes, minas): el 5.º número del lugar, que hasta hoy solo llevaban las instancias
  («mapa,x,y,radio,**z**[,zona]»). Va cuando el grupo es de un punto (radio ≤ 15 yd) y su z está a más de 6 yd del
  terreno de ese lugar (o en un hueco del terreno). Lo lee `tools/datos.py` del juego instalado (`tools/casc.py`:
  los trozos MCNK de cada pedazo, su altura y sus huecos).
- `AlfaDatos.Mundo(ref)` y `AlfaDatos.Lugares(ref)`: en un continente esa altura sale como **`alt`**; `z` sigue siendo
  solo la de dentro de una instancia (así nada que mira `z == nil` para «afuera», como `Alfa_Comercio/RecetasZona.lua`,
  cambia).
- **`AlfaDatos.Altura(ref, c, wx, wy) -> z | nil`** (nuevo): la altura del lugar de `ref` (PNJ > 0, objeto < 0) más
  cercano a ese punto del mundo (a lo más 20 yd más su radio); sin punto, la del primer lugar con altura. Vale para
  continentes (`alt`) e instancias (`z`). `nil`: está sobre el terreno o no se sabe (el buscador decide como hoy).
- La guía ya la pasa: los puntos que elige `MotorPasos.lua` llevan `alt`, y `MotorFlecha.lua` la da a
  `N.Viaje.Destino(..., { z = alt })` → `t.z` → el 4.º valor de `V.MundoDestino()` (lo que `Seguir.lua` ya usa como
  `tz` del último tramo y el buscador recibe como `op.z2`). La de dentro de una instancia **no** se pasa (desde afuera
  la ruta va a la entrada). `Rutas/Datos.lua` (`BD.Lugares`: Ciudades, «Llévame a la misión», el índice de misiones) y
  `CercaBuscar.lua` también ponen `z = l.z or l.alt`, que ya daban a `Nav.Destino`.
  **Equipo 2:** con `z2`, la llegada es el piso de esa altura (y nunca el suelo escondido); sin `z2`, lo de hoy.

**Para todos: la zona de cada lugar.** La zona (6.º número) sale del **terreno del juego** (el área de su trozo MCNK,
subiendo por `AreaTable` hasta un área con mapa en `UiMapAssignment`), no de la rejilla de `/alfa mapas`. Forjaz y
Entrañas son edificios (su terreno dice Dun Morogh y Tirisfal): un lugar en su marco que no está sobre el terreno es
de la capital. La rejilla queda de respaldo (sin el juego instalado). Nada cambia en cómo se lee (`AD.EnMapa`, `zona`).

**Bando.** Todo PNJ que elige `MotorPasos.lua` (instructores de clase, candidatos de las guías de oficio, quien da o
recibe una misión, quien vende, de quién sale un objeto) es de tu bando o neutral; uno del otro bando solo si no hay
otro. Los PNJ de tu bando nunca son «de quién sale» (no se les puede matar).

## Qué hice (y qué causa raíz resuelve)

### 1. El instructor de tu bando (coordenadas C1; plan, causa 8)
`MotorPasos.lua` `deEntrenador`: los instructores de tu clase salen del índice `AD.Instructores(0, clase)` (antes
recorría todos los PNJ) y solo los de tu bando o neutrales; los del otro, solo si no hay ninguno (la lista se guarda
por clase **y bando**). Lo mismo para todo lo que elige un PNJ:
- `puntosCandidatos` (instructores y vendedores de las guías de oficio que trae Rutas): de tu bando primero.
- `deRefs` (nuevo): quien da (`aceptar`) o recibe (`entregar`) una misión, el más cercano de tu bando; uno del otro
  solo si no hay otro (como `BD.FinDe`).
- `puntosFuentes`: un PNJ de tu bando nunca es «de dónde sale» (el Queso suizo de Alterac lo «soltaba» el general
  Marcus Jonathan, élite 62 de Ventormenta).
- `puntosVende` ya filtraba; maestros de vuelo, posadas y «Buscar cerca» (`CercaBuscar`, `Ciudades`, `Montar`,
  `Builds/Avisos`) ya filtraban: revisado, sin cambio.

### 2. «Completa» con la fuente que conviene (caso, C6/R6; plan, causa 8)
- Lo que pide una misión (`puntosFuentes(..., deMision)`): primero los de tu nivel (nivel mínimo ≤ el tuyo + 8; élites
  sí, por las misiones de grupo; los raros no, casi nunca están); si no hay, los demás (nunca los de tu bando). Cada
  nivel por encima del tuyo + 2 cuenta 30 s más (entre dos parecidas gana la de tu nivel; si todas son altas, la menos).
  Quien lo vende (sin límite, de tu bando o neutral) cuenta siempre: comprar es lo más rápido.
- `elegir` acepta una **ancla** (a dónde vas después): para lo que se junta de una misión, quien la recibe
  (`deRefs(m.fin)`). Cada punto suma lo que falta de él a la ancla, y los de otro continente entran con `CRUCE` (900 s:
  un barco o portal). Así el Huevo gigante de la Sorpresa de almejate sale de los rocs de Tanaris junto a Gadgetzan,
  aunque estés en Ventormenta (antes: la Sombra celeste de nivel 55 del Paso de la Muerte; con solo el filtro de nivel
  habría salido el búho de las Tierras del Interior, del otro lado del mar respecto de Dirge).

### 3. La altura de los PNJ y objetos (caminos, C5; plan, causa 6)
`tools/datos.py`: guarda la z de **todos** los puntos (antes solo dentro de las instancias) y la clase `Terreno` lee
del juego instalado el área, la altura (los 145 vértices de cada trozo, con sus cuatro triángulos) y los huecos de cada
trozo MCNK. Un lugar de un punto (radio ≤ 15 yd) a más de 6 yd del terreno lleva su altura. Ver el contrato.

### 4. La zona correcta (coordenadas C4)
`datos.py` `zona_terreno` (`a_mapa` la usa primero): el área del trozo de terreno → `AreaTable` hacia arriba → el
mapa de `UiMapAssignment`; Forjaz y Entrañas por la altura. Lo usan los lugares (`lugares`) y la zona de cada misión
(`zona_de_mision`, el índice «misiones de la zona»). `DatosPropios.lua`: un lugar dentro de una instancia ya no hereda
la zona del de afuera que lo precede (gastaba tres preguntas por mapa y caía al respaldo).
`tools/mapas.json` contra el juego: `python -I tools/datos.py --mapas` (6 s, código 1 si un mapa se movió más de 1 yd,
falta o sobra); `datos.py` lo avisa en cada corrida (`AVISO MAPAS`).

### 5. El caso de Toxic: Cocina 225 → Artesano
Los datos lo confirman: la misión 6610 («Clamlette Surprise» / Sorpresa de almejate, nivel mínimo 35, Cocina 225) la
da y la recibe solo Dirge Hojágil (8125, Gadgetzan, Tanaris 52,6 28,1; mundo 1, −7168, −3850), sobre el terreno (sin
altura). Pide 12 Huevo gigante (12207), 10 Carne de almeja picante (7974) y 20 Queso suizo de Alterac (8932); los avisos
6612 (Alianza) y 6611 (Horda) solo mandan con él. **Sonda S4** (solo lectura) en `DatosPropios.lua`
(`AD.SondaInstructor`): al abrir la lista de un instructor de oficio (`TRAINER_SHOW` + `IsTradeskillTrainer`) anota los
servicios que son un rango (los que se llaman como el oficio que piden, `GetTrainerServiceSkillReq`) con su rango, si
ya lo sabes y lo que piden, en `AlfaNucleoDB.sondas.instructores[npc]` (los últimos 6). `/alfa datos instructor` lo
dice y hay un punto en `/alfa confirmar` (Núcleo, «Los datos de Alfa»: «¿Quién enseña Cocina Artesano en Forever?»).

## Antes y después (medido)

| Qué | 1.5.7 (HEAD) | Ahora |
|---|---|---|
| Guerrero de la Alianza en 9 maestros de vuelo de la Alianza: instructor de la Horda | 5 de 9 | 0 de 9 |
| Orco guerrero en 13 maestros de vuelo de la Horda: instructor de la Alianza | 4 de 13 (Kargath, Grom'gol, Sentencia y Gadgetzan) | 0 de 13 |
| «Completa» 6610 desde Ventormenta (nivel 35) | Sombra celeste 7376, nivel 55, otro continente | Roc 5428, nivel 41-43, a 232 yd de Dirge |
| «Completa» desde Gadgetzan / Theramore | — | Roc 5428, a 232 / 384 yd de Dirge |
| Queso suizo de Alterac desde Ventormenta | matar al general 466 (Alianza, élite 62) | comprarlo (comerciante 483) |
| Lugares de PNJ en continentes con altura | 0 | 2 867 de 32 229 (8,9 %): Ventormenta 319, Orgrimmar 265, Forjaz 248, Entrañas 231, Darnassus 83, Cima del Trueno 15, fuera de capitales 1 706 |
| Lugares de objetos del mundo con altura | 0 | 6 042 de 34 944 (17,3 %; minas, mesas, muelles) |
| Lugares de PNJ con otra zona que la del terreno | 1 036 (3,2 %; 890 fuera de capitales) | 0 |
| Lugares de objetos con otra zona | 1 209 (3,5 %) | 0 |
| `tools/mapas.json` contra `UiMapAssignment` | sin revisar | 59 de 59 mapas a 0,00 yd |
| Paquete `Alfa_Datos` | Pnj 828 KB, ObjetosMundo 715 KB | 832 KB, 728 KB (+17 KB) |
| `python -I tools/datos.py --sin-comparar` | 45 s | 68 s (lee el terreno de cada pedazo) |

La comparación con Polestar de `docs/notas-1.4.6/datos.md` baja («los mismos mapas»: PNJ 83,1 → 79,2 %, objetos
78,6 → 77,7 %): Polestar ponía la zona como la rejilla; ahora es la del terreno, que es la que dice el juego.

Pares de zona que más cambian (antes → ahora): Baldíos → Durotar 85, Un'Goro → Tanaris 75, Elwynn → Bosque del Ocaso
53, Mulgore → Cima del Trueno 52, Baldíos → Marjal 40, Los Humedales → Loch Modan 38, Bosque del Ocaso → Tuercespina 34,
Teldrassil → Darnassus 27.

## Pruebas

- **`tools/banco/prueba_158_destinos.lua`** (nueva, `BANCO_FIEL=1`, guerrero humano de la Alianza 35 y un orco de la
  Horda): instructor de tu bando (1a, 1b), «Completa» de tu nivel y cerca de Dirge y el queso que no sale de tu bando
  (2), `AlfaDatos.Altura` en Ventormenta, Forjaz y Entrañas y nada sobre el terreno (3a), la flecha de la guía le da
  la altura al buscador (3b), la zona del terreno en 7 lugares (4) y la sonda del instructor (5).
  `python -I tools/falla_antes.py prueba_158_destinos.lua`: **sí falla con HEAD** (9 errores, los 7 pasos); con lo de
  ahora, 0.
- `tools/banco/prueba_150_jugador.lua`: cada destino de `entrenar` y `comprar` (y de `aceptar`/`entregar` cuando el PNJ
  es quien la da o la recibe en los datos: Ursangous suelta el objeto que empieza la 23 y sí se le mata) es de tu
  bando. Pasa con las 10 razas. **No falla con HEAD** (lo predijo el análisis: `guias.py` pone los pasos `T` en
  pueblos con 3+ instructores propios), por eso la prueba que falla primero es la 158.
- `python -I tools/prueba_datos.py`: 73 casos, 0 fallas (sin juego, `datos.lugares` sigue como antes).

## `tools/prueba.py` con `ALFA_DIST=dist158-destinos` (02/12, árbol compartido con los demás equipos a medio camino)

Se cayó al final en `IDIOMAS AL DÍA`: `src/Alfa_Mundo/Textos.lua:471` (bloque «1.5.8 (bordes)», equipo 6) tiene una
cadena cortada (un `\n` real dentro de `"..."`: el script por heredoc perdió la barra). Antes de eso fallaron, y
ninguna es mía:
- Navegación (equipos 2 y 3, a medio camino): `prueba_149_eta`, `149_flecha`, `150_flecha`, `150_rutas_sanas`,
  `150_senderos`, `151_navegacion`, `152_senderos`, `155_detalles`, `155_flecha`, `155_senderos`, `155_viajes`,
  `158_buscador`, `158_caso_toxic` (1 de 40 muestras del minimapa), `158_cima`, `158_desvio`, `158_montado`.
- `prueba_158_ciudades`: solo Forjaz (88 caminos llegan a la montaña de arriba **con** la altura de mis datos: z 502
  contra 601; es el buscador). Ventormenta y Entrañas, bien: la prueba del equipo 7 ya usa `alt` y `AlfaDatos.Altura`.
- `prueba_143_nucleo`: Alfa_Mundo guarda 672 KB (techo 600). Medido: con el `DatosPropios.lua` de HEAD en mi build
  sigue en 672, y con el `Trayecto.lua` de HEAD, 671: no es de aquí (algo más de Alfa_Mundo).
- `prueba_156_datos` (la lista de objetos sale en 66-135 cuadros, tope ~70): A/B en mi build con los datos y el
  `DatosPropios.lua` de HEAD da lo mismo (126-132): es la carga de la máquina, no el paquete.
- `prueba_156_ruido` y `145_ux`: faltan las notas de la 1.5.8 (`Novedades.lua`, coordinador).
- `prueba_157_integracion` (un cuadro de 69 ms): sola pasa.
- `tools/legal.py`: `Alfa_Senderos_Kalimdor_5` sin su aviso de CMaNGOS (equipo 1), `CREDITOS.md`,
  `Alfa_Mundo/CostaDatos.lua` (equipo 6) y la huella de `Alfa_Viajes/Andar.lua`, que el equipo 4 cambió después de mi
  `--huellas`. `tools/integridad.py`: 0 problemas. `tools/trampas.py`: ninguna nueva.

## Lo que no se pudo / lo que no es mío

- **«Pueblo enemigo: Gadgetzan»** (caso C6): vive en `motor/Alfa/Viaje/Seguir.lua` (`puebloEnemigo`, equipo 3) y en
  la facción de los nodos (`Alfa_Viajes`, equipo 4). Propuesta: saltar un nodo del otro bando si a < 300 yd hay uno
  de tu bando o de los dos (Gadgetzan 39/40, Bahía del Botín 18/19, Vista Eterna 52/53; en `V.Nodo` la facción 3 =
  los dos). No lo toqué.
- **La Enciclopedia** pasa `s.z` de `AD.Lugares` a la flecha: en un continente debería pasar `s.z or s.alt`
  (`Alfa_Enciclopedia/Datos.lua:95`, `Fichas.lua:767`, `Pagina.lua:67`, `Ventana.lua:84`, `Coleccion.lua:570`). No es
  mío.
- Si la sonda dice que en Forever el instructor de la capital ya enseña Artesano, la guía de Cocina
  (`Of.MisionRango`) tendría que mandar con él en vez de con Dirge: no lo cambio sin el dato del juego.
- La zona de la Isla Zephras (2521 y 2665 con el mismo marco) sigue en 2521.

## Para el coordinador

- **`tools/prueba.py`** (equipo 7): conviene una línea MAPAS con `python -I tools/datos.py --mapas` (6 s; sale 1 si
  `tools/mapas.json` ya no es lo que trae el juego). `prueba_158_destinos.lua` ya entra sola (2 s).
- `src/Alfa_Mundo/Textos.lua:471` (equipo 6) rompe `textos.py aldia` y corta `prueba.py`: ver arriba.
- Regeneré `src/Alfa_Datos` una vez con `python -I tools/datos.py` (cambian `Pnj.lua`, `ObjetosMundo.lua`,
  `Indices.lua` y `tools/datos_resumen.json`), corrí `tools/integridad.py` y `python -I tools/legal.py --huellas`
  (re-anota TODAS las huellas de lo de terceros que haya en disco: si otro equipo regenera `Alfa_Viajes` o
  `Alfa_Senderos_*` después, hay que volver a correrlo al integrar).
- Textos nuevos (9) en `src/Alfa_Nucleo/Textos.lua` y `textos/<loc>/Alfa_1.5.8-destinos.json`; corrí
  `tools/textos.py generar`. Los 10 que `estado` dice que faltan no son míos.
- `tools/datos.py` importa `tools/senderos_terreno.py` (equipo 1) solo para `pedazos`, `trozos`, `esquina`, `T` y
  `CH`; si el equipo 1 los cambia de nombre, `Terreno` falla y `datos.py` sigue con la rejilla (avisa).

## Qué revisar en el juego (Toxic)

1. **Guerrero de la Alianza en Villa del Lago o Costasur:** abre una guía de nivel con el paso «Entrena tu clase» (o
   `/alfa guia` y salta a uno): la flecha va con un instructor de la Alianza (Villadorada / Menethil), nunca a Rocal ni
   a Entrañas.
2. **Guía de Cocina, rango Artesano, desde Ventormenta:** el paso «Completa» de la Sorpresa de almejate manda a los
   rocs de Tanaris (junto a Gadgetzan), no al Paso de la Muerte; el queso, a un comerciante.
3. **Ventormenta, Entrañas y Forjaz:** con la flecha a un instructor de Cocina, la flecha te lleva por las calles (no
   por debajo) y dice «llegaste» junto a él, no en las ruinas de arriba (depende también del equipo 2).
4. **Tuercespina, Campamento Rebelde:** el rastreador dice «En Tuercespina», no «En Bosque del Ocaso»; en Cima del
   Trueno, «Cima del Trueno».
5. **La sonda:** con Cocina 225, habla con el instructor de Cocina de Ventormenta, abre su lista y escribe
   `/alfa datos instructor`. Si dice un rango que pide 200 o más, Forever cambió el Artesano: avísanos.

## CHANGELOG

- Español:
  - La flecha te manda con un instructor de tu bando: antes, un guerrero de la Alianza en Villa del Lago o Costasur iba
    con uno de la Horda.
  - «Completa» busca lo que pide la misión entre las criaturas de tu nivel y cerca de quien la recibe (la Sorpresa de
    almejate ya no manda a criaturas de nivel 55), y nunca de matar a alguien de tu bando: si se vende, a comprarlo.
  - Alfa sabe en qué piso está cada PNJ de Ventormenta, Forjaz y Entrañas, y la flecha se lo dice al buscador de
    caminos.
  - Cada lugar está en la zona que dice el juego: el Campamento Rebelde ya no sale «en Bosque del Ocaso» ni Cima del
    Trueno «en Mulgore».
  - `/alfa datos instructor`: qué rangos enseña de verdad el instructor de oficio que abriste.
- English:
  - The arrow sends you to a trainer of your own faction: before, an Alliance warrior in Lakeshire or Southshore was
    sent to a Horde one.
  - "Complete" looks for what the quest needs among creatures of your level and close to whoever takes the quest
    (Clamlette Surprise no longer sends you to level 55 creatures), and never from killing someone of your faction: if
    it's sold, you buy it.
  - Alfa knows which floor each NPC in Stormwind, Ironforge and the Undercity is on, and the arrow tells the path
    finder.
  - Every place is in the zone the game says: the Rebel Camp no longer shows "in Duskwood" nor Thunder Bluff "in
    Mulgore".
  - `/alfa datos instructor`: which ranks the profession trainer you opened really teaches.
