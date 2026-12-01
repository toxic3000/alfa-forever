# 1.5.1 — Equipo A (mapa)

Pruebas nuevas: `tools/banco/prueba_151_mapa.lua` (15 pasos) y `tools/banco/prueba_151_mapa_servicios.lua`
(juego fiel). Las dos **fallan con HEAD** (`python -I tools/falla_antes.py`: cada paso, 19 + 4 errores) y pasan ahora.

## Qué se hizo

### 1. Capas que no hacían nada
- **«Servicios»** (`maps.servicePins`, apagada de fábrica) y **«Servicios en el minimapa»** (`maps.serviceMinimap`):
  `Servicios.lua` publica ahora `maps.services` con los **buzones** (objetos del mundo de clase «buzon», ~60),
  el **banco**, la **casa de subastas** y los **establos** de tu zona (banderas de `pnj_info` en crudo, como lo demás
  del índice; a quién atiende, de `ServiciosDatos.lua`). Un solo índice para entrenadores, provisiones y servicios
  (se arma igual: con un mapa abierto, fuera de combate, unos ms por cuadro). El minimapa solo con su interruptor.
  No repite lo que ya tiene capa propia (posaderos = «Posadas», reparar = «Comida, agua y reparación»,
  entrenadores = «Tus entrenadores»); la ayuda del interruptor lo dice. Ícono por servicio (`map:mailbox/bank/auction/stable`).
- **«Pasos que siguen, numerados»** (`nav.upcomingPins`): archivo nuevo `src/Alfa_Mundo/Siguientes.lua` (en el .toc):
  la capa `nav.upcoming` con un pin numerado (1, 2, 3) en el lugar de los 3 pasos siguientes al vivo que tienen lugar
  (`AlfaGuia.PasoVivo/Vista/Total`, solo lectura; se salta hechos, omitidos y «na»). Se rehace con los mensajes
  `ALFA_GUIA*` (una vez por ráfaga, 0,5 s). Mapa de Alfa y del juego (con `nav.worldPins`), no en el minimapa.
- `nav.goals` sigue en `CAPAS_MOTOR` sin quién la publique (no estaba en el encargo; las metas del paso salen con
  `nav.spots`). Para otra versión: o se publica o se quita de la lista.

### 2. Capas publicadas que el mapa de Alfa no dibujaba
`Marcas.lua` `CAPAS_MOTOR`: `comodidades.fantasma` (reemplaza a la vieja `qol.death`, también en `SIEMPRE`),
`rutas.rutaGrupo` (en `SIEMPRE`), `manada.guaridasMapa`, `manada.notas`, `manada.spots`. Cada una se prende y apaga
en su propia página (su dueño usa `Pn.Visible`). **Bug de paso:** las capas de otros módulos se dibujaban ANTES que las
de aquí, y de cerca cientos de hierbas y minerales llenaban el tope de 320 pines: el destino o tu cuerpo ya no salían.
Ahora: primero los esenciales de módulos (tus marcadores), luego `CAPAS_MOTOR`, luego los demás módulos.
- **Para el coordinador (archivos de otros equipos):** que M, minimapa y mapa de Alfa muestren lo mismo depende de cómo
  publica cada dueño: `Guaridas.lua` (`minimap = false`), `Notas.lua` y `RutaGrupo.lua` deciden su minimapa. Yo no los toqué.

### 3. Rendimiento
- **P2** nombres de zona: `Geo.Nombre` una vez por zona y sesión (`nombresZona`; lo que no tiene nombre se vuelve a
  preguntar al cambiar de zona) y después de las revisiones baratas (tamaño, a la vista). Banco: 200 llamadas en 5
  cuadros → 0. Lo que mide cada etiqueta también se guarda (`medidas`, se olvida con `Mc.OlvidarEtiquetas` y el estilo).
- **P3** mapa del juego (`Pines.lua pintarMundo`): el mismo pin en el mismo marco con el mismo nivel no se vuelve a
  vestir (`f.amNivel`; el estilo y los íconos lo olvidan). Banco: 61 → 0 al poner un pin en otra capa.
- **P4** minimapa: índice por capa de continente y celda de 500 yd (`indiceMini`, rehecho por versión de capa; lo que no
  tenía lugar se reintenta al cambiar una capa). Solo las capas con `borde` (el destino) se recorren enteras.
  `MM.revisados` para el banco: 3001 → 1 pin revisado. Sin cierres por dibujo (`DM` + `uno`).
- **P5** grupo: las unidades (`RAID`/`PARTY` fijas) y el color y nombre de cada una se arman en `GROUP_ROSTER_UPDATE`.
  Banco: 300 latidos en banda, +302 KB → ~0.
- **P6** `Ventana.lua`: mientras `Lz.Pendiente()` con el mapa quieto, cada cuadro solo `Lz.Colocar` (`recolocarLienzo`);
  al terminar, un solo redibujo completo. Banco: `Mc.Colocar` 10 → 1 en 10 cuadros.
- **P7** basura: `Rastro.lua` ya no arma `table.concat({acento()})` en cada movimiento; `LineaJuego.lua` reusa la paleta
  con tinte y la tabla `usados`; el pie de `Ventana.lua` sin tabla ni `concat` cada 0,1 s.

### 4. Visual
- **V1** tu flecha en el mapa de Alfa se mueve y gira en cada cuadro (`Mc.MoverYo`, solo posición y giro) con la
  ventana a la vista; lo demás sigue en el latido.
- **V2** nombres de zona sin encimarse: candidatos ordenados (tu zona, la del destino de la flecha, luego las más
  grandes); el que tocaría a otro no sale (al acercar vuelve). `Mc.NombresEncimados` ya cuenta también dos nombres
  de zona (antes los dejaba pasar a propósito).
- **V3** la línea de la ruta del minimapa y del mapa del juego ya no dibuja lo caminado: `Tr.Avance` (el mismo
  `avanzar` del mapa de Alfa, que ahora acepta caminos sin `clave`) y la línea sale de ti al punto que sigue. Con el
  mapa del juego abierto se redibuja cada 10 yd caminadas.
- **V4** pie: el nombre de la zona se recorta con «…» antes de las coordenadas; el rango de niveles se esconde si no cabe.

### 5. Mejoras
- Botón **«Seguirme»** (`ic-seguir`) bajo «Centrar en mí»: la vista se desliza tras de ti sin cambiar el zoom (la rueda
  acerca desde el centro); se apaga al arrastrar el mapa o al ir a otro lugar (buscar, zona, marcador). `V.Seguir(on)`,
  `V.Siguiendo()`.
- **La última vista**: si cierras y reabres en menos de 3 min, el mapa vuelve a donde lo dejaste, **solo si lo moviste o
  acercaste** (si no, se abre sobre ti como siempre: así lo esperan `prueba_150_terreno` y `prueba_150_mapa_visita`).
  Ajuste nuevo `mundo.recordarVista = true` (fila en la página Mundo). `fabrica.py`: 4 rutas nuevas en el árbol (una es
  esta; las otras son de otros equipos). `V.Vista()` da centro y zoom.

### Segunda revisión (encargo del coordinador)
- `Servicios.lua` `Sv.Indexar`: ya no mira de golpe con `D.Campos` los ~1000 objetos del mundo para hallar los buzones (era
  un tirón al abrir el mapa). La lista lleva solo sus ids (id < 0) y `leer()` mira si cada uno es buzón dentro del
  presupuesto por cuadro de `paso()`. Prueba: `prueba_151_mapa_servicios.lua` paso 1c (antes: 981 objetos mirados al
  pedir el índice; ahora 0, y los buzones siguen saliendo).
- `Trayecto.lua` `progreso` (el avance de cada ruta, que ahora también pide LineaJuego con `Tr.Avance`) crecía sin tope:
  una clave nueva con 8 guardadas vacía las viejas (`nProgreso`, `Tr.CuantosAvances()` para el banco). Una ruta sin
  avance guarda `false` y `avanzar` sigue devolviendo nil lejos de la ruta. Prueba: `prueba_151_mapa.lua` paso 4c2
  (antes: 51 claves guardadas tras 50 rutas; ahora ≤ 8).

### Encargos del coordinador
- `prueba_150_indices_basura.lua` intermitente: **era el banco bajo carga, no un problema real.** El armado tiene tope de
  1 ms por cuadro; con la máquina ocupada tomaba más rondas de `RUN_TIMERS`, cada ronda corre todos los relojes del
  banco (~200 KB de basura ajena) y a veces no terminaba en 400. La escena ahora congela el reloj fino
  (`debugprofilestop` = 0) mientras arma: cada índice de un tirón, cuenta estable (Peligros ~14,6 MB, Servicios ~1,5 MB).
  Corrida 2 veces seguidas: 0 errores. (Peligros y Servicios no cambian de forma de armarse.)
- `Marcas.lua` latido → `N.Kit.Latir(ag)` (`tools/latidos.py` sin líneas de Alfa_Mundo). `Trayecto.lua` ficha →
  `K.OPACIDAD.tarjeta`.

## Escenas corridas
Todas las de `tools/banco` que nombran `Alfa_Mundo/AlfaMundo/Marcas/Pines/LineaJuego/Servicios` (66) con
`ALFA_DIST=dist151-a`: tras la segunda revisión, las 65 con 0 errores (incluidas `prueba_150_indices_basura` y `prueba_140_mundo`). En la primera corrida, 64 de 65: Falla `prueba_140_mundo.lua` (paso 69, la tarjeta compacta del viaje «mide 57-59 de alto»): **no es del mapa**, es `motor/Alfa/Nav/Arrow.lua` del equipo de navegación (con el Arrow.lua de HEAD en el mismo build pasa con 0 errores). `prueba_letras` y `prueba_botones` con `BANCO_PAGINAS=mundo`: 0 errores. `prueba_150_mapa_visita` y `prueba_150_terreno` fallaban con la primera versión de «la última vista» (reabría en la vista vieja aunque no la movieras); arreglado: solo se recuerda si moviste o acercaste el mapa. `textos.py estado`: 0 faltan. `revisar.py`: sin
errores. `globales.py`: 0. `sin_polestar.py`: 0.

## Pendiente
- `nav.goals` sin publicador (ver arriba).
- Que guaridas/notas/ruta del grupo salgan también en el minimapa es decisión de sus dueños (Manada, Rutas).

## Para revisar en el juego
1. Prende «Servicios» (Capas > Viaje y servicios) en Orgrimmar/Ventormenta: buzones, banco, subasta y establos; clic
   en uno y la flecha te lleva. Con «Servicios en el minimapa», también ahí.
2. Con una guía activa, prende «Pasos que siguen, numerados»: 1, 2, 3 en los lugares de los pasos siguientes (mapa de
   Alfa y M).
3. Muere: tu cuerpo y el espíritu sanador salen en el mapa de Alfa (además de M y minimapa). Notas y guaridas de la
   manada, también.
4. Camina con el mapa de Alfa abierto: tu flecha se mueve suave; prueba «Seguirme» y arrastra para apagarlo. Cierra y
   reabre tras moverlo: vuelve a donde estabas; sin moverlo, se abre sobre ti.
5. Con una ruta, mira el minimapa y M: la línea empieza en ti, sin lo ya caminado.
6. Aleja el mapa al continente entero en alemán o francés: nombres de zona sin encimarse y el pie sin montarse en las
   coordenadas.

## CHANGELOG
- ES: «Servicios» en el mapa ahora sí marca buzones, banco, casa de subastas y establos de tu zona (y, si quieres, en el minimapa).
  / EN: The map's "Services" layer now really marks your zone's mailboxes, bank, auction house and stables (and on the minimap if you want).
- ES: «Pasos que siguen, numerados» pone 1, 2 y 3 donde te llevan los próximos pasos de la guía.
  / EN: "Upcoming steps, numbered" puts 1, 2 and 3 where the guide's next steps take you.
- ES: El mapa de Alfa ahora muestra tu cuerpo y el espíritu sanador, la ruta de tu grupo, y las notas, guaridas y lugares de la manada; el destino nunca se queda fuera por muchas hierbas o minerales.
  / EN: Alfa's map now shows your corpse and the spirit healer, your group's route, and the pack's notes, dens and spots; the destination is never left out because of many herbs or ores.
- ES: Tu flecha se mueve suave en el mapa, los nombres de zona ya no se enciman y la línea de la ruta en el minimapa y el mapa del juego empieza en ti.
  / EN: Your arrow moves smoothly on the map, zone names no longer overlap, and the route line on the minimap and game map starts at you.
- ES: Botón «Seguirme» en el mapa de Alfa, y si lo reabres pronto vuelve a donde lo dejaste.
  / EN: New "Follow me" button on Alfa's map, and reopening it soon brings you back to where you left it.
- ES: El mapa se siente más ligero: menos trabajo al moverlo, en el minimapa y con grupo o banda.
  / EN: The map feels lighter: less work when moving it, on the minimap and in a group or raid.
