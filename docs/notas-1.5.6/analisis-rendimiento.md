# 1.5.6 — Análisis de rendimiento y fluidez

Área: lo que se siente al entrar y al jugar (tiempo, tirones, memoria, basura). Todo medido sobre HEAD
(1.5.5, `a535249`) armado en `dist156-rendimiento`, con escenas nuevas `tools/banco/analisis156_rendimiento_*.lua`
(lista al final). Los números son del banco (Lua 5.1 de lupa, la misma familia que el juego) con el juego fiel
(`BANCO_FIEL=1`); la máquina estaba compartida con otros agentes: ±20-30 % entre corridas. Para el **orden** de
los problemas sirven tal cual; para los milisegundos del juego, ver el hallazgo 10 (calibrar con el juego real).

Un cuadro a 60 fps son **16,7 ms**: una llamada de más de 8 ms ya roba medio cuadro; una de más de 16 ms se ve
como saltito; una de más de 50 ms se siente como «se trabó».

## 1. Resumen

1. **La primera misión que entregas en cada sesión congela el juego ~0,12 s** (111-124 ms en UN cuadro y 22 MB):
   el aviso de «Sigue la cadena» pide `AlfaDatos.Siguientes` y eso arma de una vez los índices al revés de todos
   los datos. Es lo peor de un día de juego simulado y tiene arreglo chico.
2. **Abrir la Enciclopedia la primera vez** son ~5 s con el juego cargando 8 ms por cuadro, un tirón de 56 ms,
   tirones de 22-25 ms cada 30 s mientras llegan nombres (y otra vez cada que la reabres), y **150-250 MB de basura**.
3. **La pantalla de carga**: Alfa compila **10,8 MB de Lua** al entrar (~256 ms en el banco). Es lo más grande de
   la entrada y **ninguna prueba lo mide** (la línea «PERFIL: lectura al entrar 26 ms» deja fuera el compilar).
4. **Los primeros 10 s después de entrar** son ligeros en total (~180 ms en 30 s), pero sus picos caen justo
   **mientras se ve la intro del lobo** (7-13 s): Senderos 19 ms a los 8 s, los datos 13 ms a los 5 s, la búsqueda
   del camino 10-12 ms (con presupuesto de 3).
5. Otros tirones concretos: abrir el mapa de Alfa (50 + 23 + 11 ms), vencer a un jefe (19-22 ms al salir de la
   pelea), la página Manada abierta (se rehace entera, 18 ms, 4+ veces por minuto) y la primera vez que abres Alfa
   (46 ms). En cambio, combate, banda de 40, cambiar de zona, saquear y el reloj de Alfa están **bien** (no tocar).

## 2. Hallazgos, por lo que se nota

### H1 · La primera misión entregada de la sesión: congelón de 0,12 s
- **Qué nota el jugador hoy:** al entregar su primera misión (a los 0,5 s), el juego se queda quieto un instante.
  Pasa una vez por sesión (o tras cada /reload), en plena subida de niveles.
- **Evidencia:** `analisis156_rendimiento_dia.lua` (el día de `prueba_140_dia`): la llamada más larga del día es
  `reloj Alfa_Rutas\Cadena.lua:293` con **120,7-124,3 ms y 22 MB**, pila: `Cadena.lua:293` (QUEST_TURNED_IN →
  `N.Despues(0.5, Ca.AlEntregar)`) → `Cadena.lua:275` (`Ca.De`) → `Cadena.lua:68` (`Cadenas.Siguientes`) →
  `Cadenas.lua:71` (`AD.Siguientes`) → `DatosPropios.lua:1170` `indices()`, que «lo que faltaba se termina de una
  vez». Medido aparte (`analisis156_rendimiento_indices.lua`): `AD.Pnj` en frío **111-112 ms en un cuadro, 22,7 MB**.
  Al entrar, la guía carga Alfa_Datos **sin** índices (`AD.Cargar(true)`, `DatosPropios.lua:212-221`), así que el
  primer pedido síncrono paga todo. Otros que pueden pedir en frío: `AD.Pnj/ObjetoMundo/DaMisiones/RecibeMisiones/
  Siguientes/ObjetivosDe*` (Rutas `Indice.lua`, `Nivel.lua:194`, `Plan.lua:297-312` vía `BD.Pnj` cuando no hay
  info, `Cadenas.Abre`). `MotorPasos.lua:1599` ya se cuida (`IndicesListos`); `CercaMisiones` y la Enciclopedia
  usan `AD.PrepararIndices` (en lotes de 4 ms).
- **Propuesta:** `Cadenas.Siguientes` / `Ca.AlEntregar` / `Cadenas.Abre`: si `not AD.IndicesListos()`, pedir
  `AD.PrepararIndices(fn)` y dar el aviso cuando lleguen (o saltarlo esa vez). Además, que `indices()` síncrono
  anote en `/alfa errores` (modo banco) quién lo llamó, y una prueba: «en el día, ninguna llamada ≥ 40 ms».
- **Cómo se nota después:** entregar misiones nunca traba; los índices se arman en lotes de 4 ms (ya existe).
- **Esfuerzo:** S. **Riesgo:** bajo (el aviso sale 1-2 s después la primera vez).

### H2 · Abrir la Enciclopedia: 5 s de juego pesado, tirones de 56 y 25 ms y 150-250 MB de basura
- **Qué nota el jugador hoy:** la primera vez que la abres, el juego se pone pesado unos segundos y da tirones; cada
  30 s mientras llegan nombres (y cada vez que la vuelves a abrir) otro saltito. En una PC modesta, la basura hace
  que el recolector del juego trabaje de más (más saltitos, también de otros addons).
- **Evidencia** (`analisis156_rendimiento_enciclopedia.lua`, `analisis156_rendimiento_tirones.lua`,
  `analisis156_rendimiento_pagina.lua MEDIR_PAGINA=enciclopedia`):
  - Trabajo de fondo: **2,4-2,6 s** de Alfa repartidos en **291-310 cuadros a 8 ms** (`N.Tarea.TOPE = 8`,
    `Reloj.lua:373`) → ~5 s con medio cuadro ocupado. El cuadro más cargado: **67-79 ms** (`N.Tarea.Medidas`).
  - **56 ms y 9,5 MB en una llamada**: `cat:objeto:fin` → `M.alCatalogo` (`Ventana.lua:1683`) → `filtrar()` de
    todo el catálogo de objetos de una vez. Un paso de `cat:objeto` llegó a 25 ms (el `ordenar` final de ~20 000
    claves, `Catalogo.lua` `ordenar`).
  - **22-25 ms** cada reordenar: `Nombres.lua:98` `reordenar` → `Cat.Ordenar(c)` sin claves → rehace las 20 000
    claves y ordena, y `M.alNombresOrden` (`Ventana.lua:1708`) vuelve a buscar todo. Corre cada
    `Nm.ORDENAR_CADA = 30` s mientras llegan nombres **y al reabrir** (segunda vez: otra vez 25 ms).
  - Basura por tarea: `registros` 39-72 MB (`Catalogo.lua:437`, `D.FuentesDe(id)` arma tablas por cada objeto),
    índices de los datos 22 MB, `misiones` 20 MB, `cat:pnj` 13 MB, `cat:objeto` 11 MB. Total **150-250 MB**
    asignados en el banco; memoria viva +25-30 MB (73-76 MB con la Enciclopedia abierta).
  - Carga `Alfa_Datos_Objetos` (2 MB de Lua: 7 ms en el cuadro en que se pide).
- **Propuesta:** (a) `alCatalogo`/`alNombresOrden`: filtrar por partes con `M.Tarea` (o solo lo visible + el
  resto en lotes); (b) reordenar sin rehacer las 20 000 claves: guardar las claves (ya existen en
  `clavesPorPartes`) y cambiar solo las filas que recibieron nombre, o reordenar en una tarea por partes; al
  reabrir, nada si no llegaron nombres nuevos; (c) `registros`: leer las fuentes sin armar tablas (`D.Campos`
  ya lo hace para el grupo) o precalcularlas (Idea grande A).
- **Cómo se nota después:** meta medible: ninguna llamada ≥ 16 ms al abrirla ni al reabrirla; basura ≤ 60 MB;
  la lista útil en < 1 s y el fondo terminado en < 2 s.
- **Esfuerzo:** M. **Riesgo:** medio (orden y filtros de la lista: tiene pruebas `prueba_137b/138/150_enciclopedia*`).

### H3 · La pantalla de carga: 10,8 MB de Lua que se compilan y nadie mide
- **Qué nota el jugador hoy:** la pantalla de carga al entrar y cada /reload; es lo único de la entrada que es
  tiempo «muerto» seguro.
- **Evidencia:** compilando con `loadstring` (lupa) cada archivo de cada `.toc` sin `LoadOnDemand` de
  `dist156-rendimiento` (un script de 40 líneas, fuera del repo): **10 773 KB de Lua, compilar ≈ 256 ms** en el banco; correrlos 26 ms; las variables guardadas
  de Toxic (1,27 MB) 16 ms y 5,6 MB. Por módulo: Rutas 1 460 KB (38 ms), Núcleo 1 307 KB (30 ms), el motor `Alfa`
  863 KB (19 ms), Manada 682, Mundo 659, Bienvenida 656, Lya 615, Comodidades 552, Bolsas 504, Mazmorras 482,
  Comercio 444, Inicio 424, Pesca 414, Enciclopedia 376, Combate 368, Builds 316, Recolección 284, Curación 274 KB.
  Memoria viva solo de cargar: **23,6 MB** (casi todo código: ~2,2 MB vivos por MB de Lua).
  - **El banco no lo ve:** `tools/banco/api.lua:640-643` compila (`loadstring`) **antes** de tomar el reloj, así que
    `PERFIL_CARGA` y la línea «PERFIL: lectura al entrar 26 ms (tope 120)» de `prueba.py` solo miden correr.
  - Comentarios y sangría son el **26 %** de lo leído (10 773 → 8 008 KB) pero solo el **9 %** del compilar
    (253 → 231 ms): ayuda poco.
  - En el juego ya se mide: `AlfaBase.medidas` (`Base/Base.lua:28`, `Base/Ciclo.lua:66-73`) y `/alfa rendimiento`
    lo imprime («Al entrar, Alfa tardó X ms en cargar sus archivos…»), pero no se guarda.
- **Propuesta:** (a) medirlo: que `perfil.py`/`prueba.py` sumen el compilar (o una línea `COMPILAR al entrar` con
  trinquete, como `sin_polestar.py`); (b) quitar comentarios y sangría **solo en el zip/instalador**
  (`empaquetar.py`), dejando la cabecera de licencia y los saltos de línea (los errores siguen con su línea;
  `revisar.py` lee `-- revisar: ok` en `dist/`, por eso no en el build); (c) lo grande, Idea B (más paquetes a
  pedido: O72/O73 siguen pendientes).
- **Cómo se nota después:** (b) ~-20 ms y -2,7 MB por carga; con la Idea B, la parte de Alfa en la pantalla de
  carga ~-25-35 %.
- **Esfuerzo:** (a) S, (b) S, (c) L. **Riesgo:** (b) bajo si se prueba el zip con `humo.py`.

### H4 · Los primeros 10 s: los saltitos caen sobre la intro del lobo
- **Qué nota el jugador hoy:** al entrar, el saludo «¡De vuelta en la manada!» (una vez al día) y las notas de
  versión se animan de 7,0 a 12,8 s; ahí mismo hay tres cuadros largos.
- **Evidencia:** `analisis156_rendimiento_entrada_tiempo.lua` (primeros 30 s a 60 fps, con los temporizadores
  esperando su hora y el reloj de Alfa a su paso; el resto del banco los corre todos de golpe). Cuadro 0 (LOGIN +
  ENTERING_WORLD, aún tras la pantalla de carga): 19-21 ms. Después, **165-189 ms de Alfa en 30 s**, con picos:
  - **8,00 s: 18,7-19,1 ms** — `Senderos.lua:90` precarga `Alfa_Senderos_Kalimdor` (4 archivos, 5,4 MB de Lua,
    `LoadAddOn` en un cuadro; aparte: 16,7 ms, 11 MB asignados, 5,5 MB vivos; Este: 14,1 ms).
  - **5,00 s: 12,8-13,7 ms** — `Motor.lua:810` carga `Alfa_Datos` (8,7 ms) y en el mismo cuadro `Guias.lua:524`
    (3,4-4,4 ms).
  - **9,0 s: 10,4-12,8 ms ×2** — `Senderos.lua:997` (la búsqueda A*), aunque su presupuesto es `MS = 3`
    (`Senderos.lua:54`): el primer pedazo (`empezar`, sacar las piezas del mapa) y el final (`cadena` y alisar,
    `Senderos.lua:846-858`) no miran el reloj.
  - 1,05 s: 8,3-8,8 ms `Alfa_Mundo\Entradas.lua:178` (salidas de zona, carga `Alfa_Viajes`).
  - INTRO a la vista de 7,00 a 12,82 s con **3 cuadros ≥ 8 ms** encima.
- **Propuesta:** (a) que las cargas escalonadas (3/5/6/8 s) esperen a que no haya intro, notas ni anuncio a la vista
  (`N.Ocupado`/`AlfaBienvenida.IntroVisible()` o `N.AlLibre`); (b) partir los Senderos de cada continente en sus 4
  archivos como paquetes a pedido (o cargar uno por cuadro, primero el de tu pedazo); (c) no juntar `Alfa_Datos`
  y `Guias.lua:524` en el mismo cuadro; (d) que el primer y último pedazo del A* también cedan.
- **Cómo se nota después:** la intro sin saltitos; meta: ningún cuadro ≥ 8 ms en los primeros 15 s (hoy 4-5) y
  ninguno ≥ 16 ms (hoy 1).
- **Esfuerzo:** (a) S, (c) S, (d) S-M, (b) M (`tools/senderos_empacar.py` + `Se.ADDONS`). **Riesgo:** bajo; (b) toca el
  instalador (carpetas nuevas).

### H5 · El mapa de Alfa: primera apertura con tres tirones y caro mientras está abierto
- **Qué nota el jugador hoy:** al abrir `/alfa mapa` la primera vez, un tropezón; con el mapa abierto, el juego
  trabaja más que con cualquier otra ventana.
- **Evidencia** (`analisis156_rendimiento_tirones.lua`, `..._pagina.lua MEDIR_PAGINA=mapa`, `..._quieto.lua`):
  - Primer cuadro: `OnUpdate Alfa_Mundo\Ventana.lua:718` (`alActualizar` → `colocar()`) **22,8-50,5 ms, 6-15 MB**;
    `tarea recoleccion.mapaMundo` **23 ms** (carga `Alfa_Recoleccion_Nodos`, 3,1 ms, y arma su índice);
    `Peligros.lua:526` **11,5 ms**. La segunda vez: clic 0 ms (bien).
  - Abierto, 60 s a 20 fps: Alfa **0,57-0,60 ms por cuadro** (quieto: 0,14) y **16-20 MB/min de basura** (quieto:
    5,8): `Peligros.lua:205` 4,7 MB/min, `Servicios.lua:248` 4,4 MB/min, `Ventana.lua:718` 3,3 MB/min,
    `MisionesColor.lua:151` 2,5-3,8 MB/min (los índices se arman mientras está abierto, al paso de 1 por segundo).
  - Las piezas se reusan (10 aperturas: 2 850 piezas solo la primera vez, `analisis156_rendimiento_mapa_marcos.lua`).
- **Propuesta:** armar Peligros/Servicios/MisionesColor y los nodos en el rato libre después de entrar (fuera de
  combate, por partes, `N.AlLibre`) en vez de al abrir; `colocar()` del primer cuadro por partes (lienzo primero,
  pines en el siguiente cuadro); con el mapa abierto, no rehacer la firma de cada capa cada segundo si nada cambió.
- **Cómo se nota después:** abrir el mapa sin tropezón (meta: ninguna llamada ≥ 16 ms) y la mitad de trabajo con
  el mapa abierto (meta: ≤ 0,3 ms por cuadro y ≤ 8 MB/min en el banco).
- **Esfuerzo:** M. **Riesgo:** medio (capas del mapa; pruebas `prueba_151_*` de mapa).

### H6 · Al vencer a un jefe: un tirón de 19-22 ms justo cuando sale el botín
- **Qué nota el jugador hoy:** al terminar la pelea con el jefe (cuando aparece el botín y todos saquean), un saltito.
- **Evidencia:** `analisis156_rendimiento_tirones.lua` fase `banda:vencer`: `oyente PLAYER_REGEN_ENABLED
  Alfa_Nucleo\Nucleo.lua:919` **22,4 ms, 3,5 MB**; en el día: `CORRER 19,3 ms Alfa_Mazmorras\Datos.lua:1572`.
  Es `alVencer` (`Mazmorras/Datos.lua:1501`) que espera al fin de la pelea (`N.FueraDeCombate`) y corre entera en
  un cuadro: `npcDelEncuentro` (`:1455`) llama `AD.Cargar()` (carga Alfa_Datos si no estaba: 8,7 ms) y, si el
  encuentro no está en los datos (las de Forever), recorre todas las mazmorras y sus jefes (`:1513-1519`,
  `indiceEncuentros`). Sola, sin pelea: 13,7 ms y 1,76 MB (`perfil.lua`, `oyente ENCOUNTER_END`). El reparto de
  `N.FueraDeCombate` tiene presupuesto de 4 ms (`Nucleo.lua:883`), pero una sola cosa larga lo rebasa.
- **Propuesta:** al entrar a la instancia (fuera de combate, en el rato libre) dejar listo el índice
  encuentro→jefe y el PNJ; `alVencer` sin `AD.Cargar` (solo si ya está cargado) y el aviso un cuadro después.
- **Cómo se nota después:** fin de jefe sin pico (meta: < 4 ms en el cuadro de salir de la pelea).
- **Esfuerzo:** S. **Riesgo:** bajo (pruebas de mazmorras `prueba_146_podio`, `prueba_147_mazmorras_combate`).

### H7 · La página Manada abierta se rehace entera, 18 ms, varias veces por minuto
- **Qué nota el jugador hoy:** con Manada a la vista, saltitos regulares; con la hermandad moviéndose, más.
- **Evidencia:** `analisis156_rendimiento_manada.lua`: rehacer la página **17,8 ms y 143 KB** cada vez; en 60 s
  a tiempo real con la manada **quieta** se rehízo **4 veces**. `Pagina.lua:2037` (ticker cada `REFRESCO = 2` s)
  compara una firma que incluye la distancia de cada lobo en tramos de 10 yardas y el minuto del reloj
  (`firma`, `Pagina.lua:1902-1930`): con gente moviéndose cambia casi cada 2 s. En el día: 20 llamadas de 11-14 ms
  (`Pagina.lua:2037` y `:50`). Primera apertura: clic 27-37 ms.
- **Propuesta:** separar lo que cambia solo (distancias, «hace X min») y actualizar esos textos en su fila sin
  rehacer la página; rehacer solo si cambia la lista o el orden.
- **Cómo se nota después:** Manada abierta sin saltitos (meta: 0 rehechas por minuto con la lista igual).
- **Esfuerzo:** M. **Riesgo:** medio (página grande, 2 066 piezas).

### H8 · La primera vez que abres Alfa (y volver a algunas páginas)
- **Qué nota el jugador hoy:** el primer clic al minimapa tarda; algunas páginas tardan igual la segunda vez.
- **Evidencia:** `perfil.py --paginas`: «VENTANA DE ALFA la primera vez: **46 ms, 12 MB**»; Hoy, clic **32-46 ms**
  (7,3 MB, 1 857 piezas); la segunda vez 8 ms. Volver a una página ya vista («otra vez»): manada 36 ms, combate 24,
  bolsas 22,6, comercio 19,1, builds 16, pantallas 15 ms (se rehacen si se marcaron sucias). Ver todas las páginas
  deja **24 625 piezas** de interfaz que el juego no borra hasta el /reload (`analisis156_rendimiento_marcos.lua`).
  Rehacer reusa las piezas (0 nuevas en 10 rehechas: bien).
- **Propuesta:** armar la ventana y Hoy (ocultos) en el rato libre tras entrar, por partes y fuera de combate; en las
  páginas que pasan de 15 ms la segunda vez, rehacer solo el bloque sucio (Bolsas ya tiene `P.BLOQUES`).
- **Cómo se nota después:** primer clic a Alfa ≤ 10 ms; volver a una página ≤ 10 ms.
- **Esfuerzo:** M. **Riesgo:** bajo-medio (memoria: ~3 MB vivos aunque no abras Alfa).

### H9 · Basura por minuto jugando: la posición del jugador se pide 1,5-3,4 veces por cuadro
- **Qué nota el jugador hoy:** nada de golpe; en PC modestas, el recolector del juego trabaja más (y quien mira la
  memoria de addons ve a Alfa subir y bajar).
- **Evidencia** (`analisis156_rendimiento_quieto.lua`, basura del banco aparte): Alfa deja **5,8 MB/min quieto,
  9,3 caminando, 16-20 con el mapa de Alfa abierto** (banco a 20 cuadros/s; en el juego, lo de cada cuadro se
  triplica a 60 fps). Lo de cada cuadro: la flecha 1,35 MB/min, `LineaJuego` 0,7-2,1, `Pines` 0,6-1,4,
  `Recoleccion\Minimapa` 1,3 caminando. `analisis156_rendimiento_posicion.lua`: `C_Map.GetPlayerMapPosition` +
  `GetBestMapForUnit` **1,5 veces por cuadro quieto y 3,4 caminando** (`Pines.lua:1128` 1,05, `Minimapa.lua:104`
  1,02, `LineaJuego.lua:352` 0,5, `Seguir.lua:981` 0,27, `Manada\Util.lua:293`, `Viaje.lua:572`…), todos por
  `N.Cliente.PosicionUnidad` (`Base/Cliente.lua:532-541`). La documentación del juego
  (`MapDocumentation.lua:437-450`) dice que devuelve un `vector2` con `Vector2DMixin`: una tabla nueva cada vez.
  `UnitPosition` ya se usa (`Viaje/Velocidad.lua:154`) y da coordenadas del mundo sin tabla.
  Prueba que no lo veía: `prueba_145_opt` mide la flecha **sin** ruta de Senderos (43 KB/min, «3 sin camino»).
- **Propuesta:** una sola posición por cuadro para todos (`N.Cliente` la guarda por `GetTime()`), y
  `UnitPosition` primero donde se pueda (afuera de instancias), el mapa solo si hace falta; agregar a
  `prueba_145_opt` la flecha siguiendo una ruta de Senderos.
- **Cómo se nota después:** meta: ≤ 1 consulta por cuadro; basura quieto ≤ 2 MB/min en el banco.
- **Esfuerzo:** S-M. **Riesgo:** bajo (en mazmorras `UnitPosition` puede no darse: el respaldo es lo de hoy).

### H10 · No hay un solo número del juego real (y el banco mide distinto de lo que se siente)
- **Qué pasa hoy:** el WTF de Toxic (1.5.5 instalada) no tiene medidas de rendimiento de Alfa: solo `errores`
  (6 viejos, 1.3.7-1.3.9). `/alfa rendimiento` imprime la carga y el procesador pero no los guarda. Y la medida
  de entrada de las pruebas (`paridad_carga.lua`, «entrar 395 ms, 54 MB») **corre de una vez lo que el juego hace
  hasta 10 minutos después** (`RUN_TIMERS` no mira la espera, `api.lua:283-301`): con la cuenta real de Toxic
  incluye podar los precios de la subasta (`Precios.lua:731`, `N.Una("comercio.podar", 600)`: 68 ms y 8,3 MB) y da
  490-610 ms la primera entrada y 294 ms después; la línea de tiempo real (H4) da 20 ms + ~180 ms en 30 s.
- **Propuesta:** (a) guardar en `AlfaNucleoDB` (anillo de 10, < 2 KB) por entrada: `medidas.last - start`,
  `medidas.login`, y de `C_AddOnProfiler` (existe en Forever: `AddOnProfilerDocumentation.lua`) por addon de Alfa
  `PeakTime`, `CountTimeOver5Ms/10Ms/50Ms` y `EncounterAverageTime` al salir; `/alfa rendimiento` los enseña;
  (b) en el banco, usar como medidas la línea de tiempo de 30 s (peor cuadro), los tirones del día (≥ 16 ms) y el
  compilar al entrar, con trinquete en `prueba.py`.
- **Cómo se nota después:** cada mejora de esta lista se puede comprobar en el juego de Toxic (antes/después), y
  el banco deja de premiar o castigar lo que no se siente.
- **Esfuerzo:** S. **Riesgo:** bajo.

### Menores (con número, por si sobra tiempo)
- **La página Bolsas abierta mientras saqueas:** cada botín la rehace entera, ~10 ms (`Bolsas\Pagina.lua:773`,
  `P.Rehacer` sin bloque en `DATOS`); `analisis156_rendimiento_botin.lua`: 17,2 ms por botín contra 2,3 con todo
  cerrado. (La ventana de bolsas, la B, cuesta 0,6 ms por botín: bien.) S.
- **Hoy abierto:** `inicio.pagina` cada 1 s, 0,9 ms y 45 KB por vez (2,7 MB/min mientras lo miras). S.
- **Logros de Lya:** `lya.logros` cada 2 min arma todos los textos (`Logros.lua:115`, 86 KB por vez). S.
- **Idiomas que no son español:** `Alfa_Textos_<loc>` / `Alfa_Ingles` cargan al entrar: 15,6 ms y 5-6 MB asignados
  más en la pantalla de carga (solo para esos jugadores). Informativo.

## 3. Lo que está bien (no tocar)
- **Cambiar de zona** (piedra, portal, mazmorra): ninguna llamada ≥ 8 ms; la más larga 4,5 ms
  (`Arrow.lua:3399`). 97 oyentes de `PLAYER_ENTERING_WORLD`, todos baratos.
- **Combate y banda de 40:** vida y auras de los 40 cada segundo, 20 s: 28 ms en total; `UNIT_AURA` ×100 en banda
  1,95 ms. Nada usa el registro de combate. El medidor y los marcos de curación, ligeros.
- **Eventos ruidosos:** `BAG_UPDATE_DELAYED` (29 oyentes) 0,08 ms; `UNIT_AURA` 0,03; `QUEST_LOG_UPDATE` 0,03;
  globo de objeto 5 s: 1 ms.
- **El reloj de Alfa sin hacer nada:** 1,9 ms y 167 KB por minuto (`perfil.py`); el presupuesto compartido
  (`N.Tarea`) y las cargas escalonadas tras entrar funcionan.
- **El mapa del juego (M) con las capas de Alfa:** abrir 1 ms, sin tirones.
- **Saquear con la ventana de bolsas abierta:** 0,6 ms por botín.
- **Sin fugas:** las páginas rehechas y el mapa reusan sus piezas; las variables guardadas tienen tope
  (`memoria.py`: 0 claves sobre su techo; `lya.historias` 137 KB con tope de 150 000 letras; comercio 710 KB podado).
- **Variables guardadas:** 1,27 MB de Toxic se leen en ~16 ms.

## 4. Ideas grandes
- **A. Los índices, armados en casa, no en el juego.** Que `tools/datos.py` precalcule y empaque en Alfa_Datos los
  índices al revés (quién da/recibe cada misión, las que siguen, objetivos por objeto y PNJ) y los registros de
  fuentes que arma la Enciclopedia. Quita de raíz el congelón de H1 (111 ms / 22 MB), ~la mitad del fondo de H2
  (`registros` 470-660 ms y 39-72 MB, `misiones` 130 ms / 20 MB) y ~22 MB vivos menos. Costo: L (formato nuevo en
  `datos.py`, `DatosPropios.lua`, pruebas de datos y `legal.py --huellas`); el paquete crece (a medir; texto
  compacto, ids nada más).
- **B. Más paquetes a pedido (O72/O73 y siguientes).** Escritorio/Asistente/Intro/Notas/Recorrido (≈400 KB) y la
  Enciclopedia (376 KB) como paquetes que cargan al usarse, con un talón que deja la página, los comandos y la API;
  después Pesca (414 KB, al equipar la caña o abrir su página) y Curación (274 KB, si está prendida). ~1,5-2,3 MB
  menos al entrar: ~-35-55 ms de pantalla de carga y -3-5 MB de memoria. Costo: L (las 40+ pruebas que leen esos
  módulos al entrar, `.toc` e instalador).
- **C. Senderos por pedazos.** Los 4 archivos de cada continente como paquetes aparte, cargando primero el de tu
  pedazo; evita el cuadro de 19 ms (y el de 14 ms al cruzar al otro continente) y baja ~4 MB vivos si solo usas
  una parte del continente. Costo: M.

## 5. Escenas y cómo se repiten
Todas con `ALFA_DIST=dist156-rendimiento python -I tools/escena.py <escena>` (las de `BANCO_FIEL`/`BANCO_PERFIL` lo
piden en su cabecera):
- `analisis156_rendimiento_tirones.lua` — la llamada más larga por fase: entrar, quieto, zona, abrir 8 ventanas,
  banda (pelea, vencer, botín).
- `analisis156_rendimiento_entrada_tiempo.lua` — primeros 30 s a 60 fps con temporizadores a su hora
  (`ENTRADA_NOVEDADES=1`: la entrada tras actualizar).
- `analisis156_rendimiento_dia.lua` — tirones ≥ 16 ms de `prueba_140_dia`, quién arma los índices en frío y lo
  largo de `N.Correr`.
- `analisis156_rendimiento_enciclopedia.lua` — la Enciclopedia tarea por tarea.
- `analisis156_rendimiento_pagina.lua` (`MEDIR_PAGINA=manada|mapa|enciclopedia|bolsas|inicio|mapajuego`).
- `analisis156_rendimiento_manada.lua`, `..._indices.lua`, `..._botin.lua`, `..._quieto.lua`,
  `..._basura_lineas.lua`, `..._posicion.lua`, `..._paquetes.lua`, `..._marcos.lua`, `..._mapa_marcos.lua`,
  `..._memoria_base.lua` (memoria por módulo, con un `modulos` a mano).
- Con la cuenta real: `BANCO_GUARDADAS=<copia en una carpeta temporal>` (nunca `tools/banco/cuentas/*.lua` ni el WTF:
  el banco escribe encima al terminar).
