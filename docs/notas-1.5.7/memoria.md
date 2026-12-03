# 1.5.7 — Equipo 5: memoria y minimapa (H5, H7 a-c, H8, P8; H4 para la 1.5.8)

Todo sale de `docs/notas-1.5.7/analisis-rendimiento.md` (H4, H5, H7, H8) y de `analisis-contenido.md` (P8).
Armado y medido en `dist157-memoria` con **HEAD + solo mis archivos** (los otros equipos tienen trabajo a medias en
la carpeta: con la carpeta entera el banco no carga, p. ej. `Viaje.xml` ya pide `SenderosPartes.lua`). El «antes» es
HEAD (la 1.5.6) en la misma carpeta y con la misma escena; el banco de medir (H6, equipo 4) no había cambiado
`mock.lua`/`api.lua` cuando medí: si cambian, repetir las escenas de abajo (los números de basura bajan, las
cuentas y los MB vivos no).

## Qué hice

### H5 · Soltar memoria (el mapa y la Enciclopedia)
- **Enciclopedia** (`src/Alfa_Enciclopedia/Catalogo.lua`, al final del archivo): `Cat.Soltar()` suelta los
  catálogos **listos** (objetos ~5 MB, PNJ ~1, misiones ~1, raros, monturas, mascotas) a los `Cat.SOLTAR_TRAS` =
  300 s sin usarlos (`Cat.Usado`: abrir, cerrar, `Cat.Pedir`, `Cat.Buscar`), fuera de combate (`N.Una` con
  `fueraDeCombate`), con la ventana cerrada. Un catálogo que se está reordenando (llegaron nombres) se deja
  terminar primero (se despausa con `M.Tarea("orden:<tipo>")` y se vuelve a mirar en 30 s); uno a medio armar no
  se toca. Se limpian también `usable`, `habilidades`, `bandoDe` y las facetas (se piden otra vez: con los índices
  del paquete, al instante). Las filas salen en el mismo orden al rearmarse (los mismos datos del paquete): lo
  que guardan por fila `Indices.lua` y `Origen.lua` sigue valiendo. Lo armado con la ventana cerrada («Buscar en
  todo Alfa», `AlfaEnciclopedia.Resultados`) también se programa para soltarse (`terminar`).
- **Los registros de AlfaDatos** (`AD.OlvidarCache`, API pública del equipo 1): al soltar la Enciclopedia (si el
  mapa de Alfa no está abierto) y al soltar lo del mapa (si la Enciclopedia no está abierta). Es el anillo de
  hasta 3 000 registros armados (~3-4 MB tras el mapa y la Enciclopedia); se rearman al pedirlos.
- **La ventana** (`Ventana.lua`): al cerrarse programa el soltar (`alCerrar`); `M.alSoltar` tira las filas de cada
  búsqueda (`est.resultados`, la lista) y marca `est.soltado`; al reabrirla dice «La guardé mientras no la usabas
  para dejarle memoria al juego. Vuelve en un momento.» (no «Es solo la primera vez que la abres»), **la ficha que
  tenías se queda a la vista** (`SetDatos({}, true)`) y vuelve a quedar elegida en la lista al terminar
  (`filtrar({kind, id})`); la búsqueda escrita y los filtros se quedan como estaban.
- **Mapa de Alfa / Recolección** (`src/Alfa_Recoleccion/MapaMundo.lua`, `Nodos.lua`): `MM.Soltar()` a los 300 s de
  cerrar el mapa de Alfa (solo si se abrió: `estabaAbierto`): los puntos de las zonas que no son la tuya
  (`porZona`), la capa publicada (`recoleccion.<tipo>`, que solo dibuja ese mapa) y los índices de nodos de las
  zonas a más de 800 yd de ti (`R.SoltarIndices(quedarse)`; el minimapa usa los de alrededor y esos se quedan).
  Al reabrir el mapa se arma otra vez por partes (lo de la 1.5.6, R5).
- **No suelto los índices de Peligros, Servicios y Misiones por color** (`Alfa_Mundo`): no son solo del mapa de
  Alfa: pintan los pines de tu zona en el mapa del juego y en el minimapa (`mundo = true`, `maps.serviceMinimap`,
  los raros de `RarosPines.lua`). Soltarlos haría desaparecer esos pines al cambiar de zona hasta abrir un mapa,
  o rearmar todo el índice (30 000 PNJ) en cada zona. Son ~1,3 MB en total.
- **`Alfa_Nucleo/Medidas.lua`**: `memoria()` devuelve el total y los 5 addons de Alfa que más pesan
  (`{ [nombre sin «Alfa_»] = KB }`); se guardan a los 30 s (`memA`) y **al salir** (`memFin`, `memFinA`) en cada
  entrada de `AlfaNucleoDB.medidas.entradas`; `/alfa rendimiento` dice «lo que más pesaba: Enciclopedia 8.8 MB ·
  Datos 5.0 MB · Rutas 3.2 MB; al salir, 24.3 MB en total». `N.Medidas.Memoria()` para quien la quiera.

### H7 · Minimapa (sin juntar los tres motores, como decidió el plan)
- **(a) Un tesoro, una vez** (`src/Alfa_Mundo/Pines.lua`): `Pn.Cubre(nombre, c, wx, wy, donde, radio)` sobre las
  celdas de 500 yd de `indiceMini`, con la regla `CUBRE["recoleccion.tesoros"] = "rares.treasure"` (la de los
  muelles, ya existía). `Pn.CELDA`, `Pn.CERCA_TESORO` = 30 yd. Lo usan `Recoleccion/Minimapa.lua`
  (`tesoroCubierto`, guardado por candidato hasta otra búsqueda o que cambie la versión o la vista de
  «Tesoros vistos») y `Recoleccion/Mapa.lua` (el mapa del juego, guardado en el índice de la zona). Solo cede
  ante «Tesoros vistos» a la vista en esa superficie (minimapa o mapa del juego).
- **(b) La Recolección duerme sin nada cerca** (`Minimapa.lua`): sin candidatos en la última búsqueda, `dibujar`
  no reubica nada (el motor se duerme) y `despertar` no lo prende al caminar; con el minimapa de Recolección
  apagado (o sin minimapa a la vista) nada lo despierta (`activo()`). El vigía de 0,5 s sigue buscando al
  alejarte un cuarto del alcance.
- **(c) LineaJuego sin basura** (`src/Alfa_Mundo/LineaJuego.lua`): `recolorear()` solo si cambió la paleta del
  Kit (`K.Paleta()` da otra tabla tras un cambio de estilo o de un ajuste del aspecto) o `nav.dotColor`;
  `Lj.Redibujar` la fuerza. Y lo que de verdad dejaba la basura: `recortar()` armaba **dos tablas por pedazo** en
  el minimapa cuadrado; ahora reusa dos.

### H8 · Basura chica
- **`lya.logros`** (`src/Alfa_Lya/Logros.lua`): `Lo.Revisar()` ya no arma `Lo.Lista()` (una tabla y un texto con
  `format` por logro): recorre `Lo.LISTA`, salta los ganados y lee solo el número de los que faltan; la tarjeta
  del festejo se arma solo para el que se ganó.
- **Peligros / Servicios / MisionesColor**: no los toqué. En el juego ya avanzan **cada cuadro** (`N.Despues(0)` =
  `C_Timer.After(0)`), 1 ms cada uno y dentro de `N.Tarea`: terminan en segundos. El «un paso por segundo, más de
  60 s» del análisis es del banco (`RUN_TIMERS(1)` corre un `After(0)` por «segundo»). Subirles el presupuesto
  con el mapa abierto quitaría lo que la 1.5.0 cuidó (que el mapa se mueva suave mientras se arman).

### P8 · Contenido chico
- **La tarjeta «Sube tu Desuello»** (`Recoleccion.lua`, `Desuello.lua`): el botón decía «Instructor de Minería».
  Ahora «Instructores» abre un menú (`K.Menu`, fuera de combate): «Instructor de Desuello» (nuevo
  `De.Instructor()`: el de tu lado más cercano que enseña el rango que te toca, de `AlfaDatos.Oficio(393)` y
  `AD.MasCercano`; si ninguno de ese rango tiene lugar, uno de un rango menor), «Instructor de Minería» e
  «Instructor de Herboristería». `M.TarjetaRuta` expuesta para el banco.
- **«Aún aprendo nombres»** (`Ventana.lua`, `vacioSin`): ya existía desde la 1.5.6 (A2), pero solo miraba el tipo
  a la vista: buscabas «Hogger» desde Objetos (cuyos nombres el juego ya sabe) y salía «No encontramos nada» sin
  más. Ahora, si este tipo no tiene nombres pendientes, suma los de todos los tipos.

### H4 · Código diferido: **para la 1.5.8** (no lo empecé)
Ver «Lo que no se pudo».

## Antes y después (banco, `dist157-memoria`)

| Qué | Antes (HEAD 1.5.6) | Después | Escena |
|---|---|---|---|
| Memoria viva a los 5 min con todo cerrado | **89,7 MB** | **74,9-75,2 MB** (-14,5 a -14,8) | `analisis157_rendimiento_memoria.lua` |
| Abrir y cerrar la Enciclopedia, a los 5 min | se quedaba todo | 70,7 → 55,7 MB (-15,0: catálogos ~7 y los registros de AlfaDatos) | `prueba_157_memoria` |
| Rearmarla al volver | — | 30-41 cuadros (~0,5-0,7 s), con la ficha de antes | `prueba_157_memoria` |
| Puntos de Recolección del mapa cerrado | 2 904 toda la sesión | 0 (y 11 → 4 índices de zona) | `prueba_157_memoria` |
| Minimapa, caminando con la guía: los tres motores | 95,5 ms/min, 582 KB/min | 53,8 ms/min, **0 KB/min** | `analisis157_rendimiento_minimapa.lua`* |
| LineaJuego (sin ruta / Recolección apagada) | 362 / 208 KB/min | 133 / 133 KB/min | ídem |
| Recolección sin nada cerca, caminando | 18,6 ms/min, 1 800 OnUpdate | **0 llamadas** | ídem |
| Recolección apagada, caminando | 1 560 despertares | 0 | ídem |
| `lya.logros` cada 2 min | 17,2 KB por revisión (banco; el análisis midió 86 KB con más historia) | 0,1 KB | `prueba_157_memoria` |

\* La escena busca cada motor por `archivo:línea` de su `OnUpdate` y esas líneas se movieron (Pines.lua 1300 →
1341, Minimapa.lua 197 → 230, LineaJuego.lua 434 → 445): el «después» se midió con una copia con las líneas nuevas.
**Para la integración:** actualizar esas tres líneas en `tools/banco/analisis157_rendimiento_minimapa.lua`
(`MOTORES`) o, mejor, buscar el motor por su archivo y el marco (`Mini.Motor()`, `Lj.Mini()`), no por la línea.

Lo que **queda** de la memoria tras soltar (atribuido con una escena temporal que recorre todo lo vivo desde `_G`
y los espacios de cada addon): marcos del banco (~2-3 MB: en el juego los marcos son memoria de C, no de Lua),
**`Alfa_Mundo/Marcas.lua` ~2,2 MB** (ver «Para el coordinador»), Senderos 1,2 MB (equipo 4), el texto de
`Alfa_Datos_Objetos` 2,8 MB (un paquete cargado no se descarga), los índices del mapa ~1,3 MB (ver arriba). La meta
del análisis (≤ 65 MB) no se alcanza solo con lo mío: con el cambio de Marcas, ~73 MB; lo demás es de Manada
(+5,2 MB al abrirla), Hoy y Senderos.

## Pruebas
- **Nueva: `tools/banco/prueba_157_memoria.lua`** (12 pasos, `BANCO_FIEL=1`): H7b, H7c, H5 Enciclopedia (se
  suelta a los 5 min y no a los 2, baja ≥ 3 MB), H5 al reabrir (dice que la prepara, la ficha sigue, rearma en
  ≤ 120 cuadros, busca por número), H5 «Buscar en todo Alfa» tras soltar (y lo que arma se suelta solo), P8 «aún
  aprendo nombres», H5 mapa/Recolección, H7a (un cofre de Recolección y el mismo en «Tesoros vistos»: 1 en vez de
  2; a 60 yd salen los dos; mapa del juego), H5 Medidas (memA, memFin, memFinA y el texto), H8 logros (< 3 KB y
  sigue ganando «Cien misiones»), P8 Desuello (no ofrece Minería; la flecha va a un instructor de Desuello), ratón.
- `python -I tools/falla_antes.py prueba_157_memoria.lua`: **sí falla con HEAD** (33 líneas).
- Escenas viejas corridas con `dist157-memoria`, todas en 0 errores: `prueba_137b/138_enciclopedia`,
  `prueba_150_datos_enciclopedia`, `prueba_150_enciclopedia_abrir`, `prueba_156_datos` (A1: «de dónde sale» en el
  globo sigue), `prueba_156_mapa`, `prueba_151_mapa`, `prueba_151_mapa_servicios`, `prueba_147/150_recoleccion`,
  `prueba_151_oficios` (el minimapa se revisa quieto), `prueba_152/153_desuello`, `prueba_156_recursos`,
  `prueba_143_lya`, `prueba_140_pulido`, `prueba_145_opt`, `prueba_150_mapa_aspecto`, `prueba_142_economia`,
  `prueba_141_materiales`, `prueba_150_mundo`, `prueba_140_mundo`, `prueba_150_o3b_raros`, `prueba_150_flecha`;
  `prueba_botones` y `prueba_letras` con `BANCO_PAGINAS=recoleccion,enciclopedia` (0 errores, 0 mudos nuevos).
  Estáticas: `revisar.py` sin errores, `globales.py` 0, `latidos.py` 0, `sin_polestar.py` 0, `trampas.py` 0 nuevas,
  `textos.py estado/aldia` al día.
- **`prueba_150_carga_entrada` (sola):** falla el tope de tiempo (801-928 ms contra 734) **también con HEAD sin mis
  cambios** (832-1 170 ms en la misma máquina, corridas alternadas): es la máquina, con nueve equipos corriendo a la
  vez. Los KB asignados al entrar no suben (50 337 con lo mío; 53 801-55 212 con HEAD). Repetirla en la integración
  con la máquina libre.

## Lo que no se pudo
- **H4 (código diferido) queda para la 1.5.8.** Es M-L y toca `tools/build.py` (texto largo por archivo en un
  `Diferidos.lua` al final de cada `.toc`), un cargador nuevo `Alfa_Nucleo/Diferido.lua` (`loadstring` con
  `@Alfa_X\Archivo.lua` para que los errores sigan con su archivo y línea), `revisar.py`/`humo.py` (compilar
  también los textos), `tools/diferidos.py` (guardián: un archivo diferido no registra nada al cargar y nadie
  captura algo que el cargador no creó) y la medida de `prueba_150_carga_entrada`. Con el tiempo que quedaba y
  nueve equipos tocando la carpeta, hacerlo a medias arriesgaba más de lo que daba (-45 ms y -1,9 MB al entrar
  con las dos fases, según el análisis). Plan para la 1.5.8, primera tanda sin talones: `Alfa_Lya/LoreMas.lua`,
  `Saberes.lua`, `LoreMisiones.lua` (~80 KB, solo suman a `M.LORE`/`M.DATOS_ZONA`: el talón es que quien lee
  `M.LORE` llame antes a `N.CargarDiferido("Alfa_Lya", "lore")`) y las clases de Builds que no son la tuya.
- **Peligros / Servicios / Misiones por color**: no se sueltan (pintan en el mapa del juego y el minimapa; ver H5).
- **Marcas.lua y Nombres.lua** no son míos: lo que retienen va en «Para el coordinador».
- La basura que queda en LineaJuego sin ruta (133 KB/min) no es de LineaJuego: viene de `Trayecto.Caminos` al
  rehacer la ruta (no es mío).

## Para el coordinador
1. **`src/Alfa_Mundo/Marcas.lua` (al final del archivo; no es de ningún equipo):** con el mapa cerrado, una capa
   que cambió debe soltar lo que el mapa guardaba de ella. Hoy `cache[nombre]` (`puntos`, ~l. 267-296),
   `dibujadas[nombre]` (`cambio`, ~l. 1462) y `porCapa[nombre]` (`juntar`, ~l. 510) se quedan con los 2 904 pines
   viejos de Recolección (~2,2 MB) aunque `MM.Soltar` ya vació la capa. Cambio exacto, al final del archivo:
   ```lua
   -- 1.5.7 (H5, equipo 5): con el mapa cerrado, lo guardado de una capa que cambió se suelta (lo rehace Latido al abrir).
   if N.Pines and N.Pines.AlCambiar then
   	N.Pines.AlCambiar(function(nombre)
   		if M.V and M.V.Visible and M.V.Visible() then return end
   		cache[nombre], dibujadas[nombre], porCapa[nombre] = nil, nil, nil
   	end)
   end
   ```
   (`dibujadas[nombre] = nil` hace que `capasCambiaron` lo vea cambiado al abrir: el mapa se coloca entero, que es
   lo que ya hace al abrirse.)
2. **`src/Alfa_Enciclopedia/Nombres.lua:54`** (no es de ningún equipo): `if not c then return end` →
   `if not c then trabajo[tipo] = nil return end`. `Cat.Soltar` ya llama `M.Nombres.Empezar(tipo)` por cada tipo
   suelto: con ese cambio se va la lista de filas sin nombre (~0,27 MB del catálogo de objetos).
3. **`tools/banco/analisis157_rendimiento_minimapa.lua`** (`MOTORES`): las líneas de los `OnUpdate` cambiaron
   (Pines.lua 1341, Recoleccion/Minimapa.lua 230, LineaJuego.lua 445); sin eso la escena da 0 llamadas.
4. Textos: `textos/<loc>/Alfa_1.5.7-memoria.json` (5 textos × 7 idiomas) y `textos.py generar` corrido; inglés en
   `Alfa_Enciclopedia/Textos.lua`, `Alfa_Recoleccion/Textos.lua` y `motor/Alfa/Interfaz/TextosCalidad.lua`
   (bloques `-- 1.5.7 (memoria)`).
5. Ajustes nuevos: ninguno (no hace falta `fabrica.py`). Migraciones: ninguna.

## Para revisar en el juego
1. Abre la Enciclopedia, busca algo, elige una ficha y ciérrala. Espera 6 minutos sin abrirla y vuelve: debe decir
   «La guardé mientras no la usabas…» medio segundo, con la ficha que tenías a la vista, y luego la lista normal
   con esa fila elegida. `/alfa rendimiento` en la siguiente sesión debe decir qué pesaba más.
2. En la lista de memoria de addons (o `/alfa rendimiento` al salir y volver): tras usar el mapa y la Enciclopedia
   y dejarlos cerrados 6 minutos, `Alfa_Enciclopedia` debe bajar varios MB.
3. Un cofre que ya viste (con «Tesoros vistos» del minimapa prendido) cerca de un cofre de Recolección: debe salir
   **un** ícono en el minimapa y en el mapa del juego, no dos.
4. Sin Minería ni Herboristería y con Desuello: la tarjeta de Recolección dice «Instructores»; «Instructor de
   Desuello» pone la flecha en el instructor de Desuello más cercano de tu facción.
5. Caminando con el minimapa cuadrado y una ruta: nada raro en la línea (se ve igual que antes).

## CHANGELOG
- ES: «La Enciclopedia y el mapa de Alfa ya no se quedan con su memoria toda la sesión: a los 5 minutos de
  cerrarlos la sueltan, y al volver a abrirlos se preparan en un momento, con la ficha que tenías.»
- EN: "The Encyclopedia and Alfa's map no longer hold on to their memory all session: 5 minutes after you close
  them they let it go, and when you open them again they're ready in a moment, with the entry you had open."
- ES: «Un mismo cofre ya no sale dos veces en el minimapa y en el mapa (Recolección y Tesoros vistos).»
- EN: "The same chest no longer shows up twice on the minimap and the map (Gathering and Seen treasures)."
- ES: «El minimapa trabaja menos al caminar: la Recolección descansa si no hay nada cerca y la línea de la ruta ya
  no deja basura.»
- EN: "The minimap works less while you walk: Gathering rests when there's nothing nearby and the route line no
  longer leaves garbage behind."
- ES: «“Sube tu Desuello” ya te lleva con quien enseña Desuello (antes decía Minería); en el mismo menú, los de
  Minería y Herboristería.»
- EN: "“Level up your Skinning” now takes you to a Skinning trainer (it used to say Mining); the Mining and
  Herbalism trainers are in the same menu."
- ES: «La Enciclopedia sin resultados te dice si todavía está aprendiendo nombres, aunque los que falten sean de otra
  pestaña.»
- EN: "When the Encyclopedia finds nothing, it tells you if it's still learning names, even when those are in another
  tab."
- ES: «/alfa rendimiento dice qué parte de Alfa pesaba más en cada entrada y al salir.»
- EN: "/alfa rendimiento tells you which part of Alfa weighed the most on each login and on logout."
