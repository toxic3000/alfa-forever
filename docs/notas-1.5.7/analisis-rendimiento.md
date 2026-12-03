# 1.5.7 — Análisis de optimizaciones (rendimiento)

Área: el paquete de optimizaciones que Toxic pidió («que se note»). Todo medido sobre HEAD (1.5.6, `2cc6f77`, sin
cambios de código en la carpeta de trabajo) armado en `dist157-rendimiento`, con el banco fiel (`BANCO_FIEL=1`,
`BANCO_PERFIL=1`) y cuatro escenas nuevas `tools/banco/analisis157_rendimiento_*.lua` (al final, cómo se corren).
La máquina estaba compartida con otros analistas: ±20-30 % entre corridas en los ms; los KB, las cuentas y el orden
de los problemas no cambian. Un cuadro a 60 fps son **16,7 ms**: más de 8 ms ya roba medio cuadro; más de 16 ms se
ve como saltito.

**Datos del juego real:** todavía no hay. El WTF de Toxic se escribió por última vez el 01/12 a las 22:08 (con la
1.5.5); la 1.5.6 se instaló el 02/12 a las 14:11 y no se ha entrado desde entonces, así que `AlfaNucleoDB` no
tiene `medidas` (R10 de la 1.5.6). Lo guardado (`python -I tools/memoria.py`, respaldo `WTF-20261202-145234.zip`):
cuenta 1 029 KB (comercio 710 KB, Lya 139 KB, mapas 63 KB), personaje 259 KB, `AlfaDB` 45 KB; 0 claves sobre su
techo. **Lo primero de la 1.5.7: que Toxic juegue una sesión con la 1.5.6 y escriba `/alfa rendimiento`**: con
`medidas.entradas` sabremos cuánto tarda Alfa de verdad en su pantalla de carga y cuánto pesan los cuadros largos.

## 1. Resumen

1. **El tirón más grande que queda jugando es cargar el mapa a pie (Senderos): 24-31 ms en un solo cuadro**, justo
   al acabar la intro del lobo (a los 13,4 s) y cada vez que cruzas de continente. Partido en sus 4 archivos
   (idea C), cada parte cuesta 5-8 ms y **73 de 73 búsquedas típicas leyeron de 1 o 2 partes** (65 de una): de 4,6-5,5
   MB vivos a 1,4-2,9 MB.
2. **Lo demás que traba en el primer minuto también es «cargar un paquete en un cuadro»** (datos de Alfa 14-15 ms a
   los 5 s, objetos 16-26 ms, viajes 8-9 ms). Hacerlo **bajo la pantalla de carga** suma ~35-45 ms a una pantalla
   de varios segundos y baja los cuadros de 8 ms o más del primer medio minuto de 9 a 1-2. Es decisión de Toxic:
   invierte «nada pesado al entrar».
3. **La idea B rinde mejor como «código diferido»** (texto que se compila al usarse: cuesta el 14 % de compilarlo
   como código, sin carpetas nuevas ni instalador): ~1,5 MB de los 11,1 MB que se compilan al entrar → ~-45 ms y
   -1,9 MB; con los comentarios fuera del zip, ~-70 ms (-18 %). Ojo: solo al entrar y al `/reload`, **no en cada
   pantalla de carga** como decía el plan de la 1.5.6.
4. **El banco se cobra a sí mismo ~1,1 KB de basura por cada llamada que mide**: la flecha y los motores del
   minimapa no dejan 2 MB/min cada uno, dejan 0-0,6 MB/min; la basura de una banda baja de 2,7 a 0,8 MB. Por eso
   **un solo motor de minimapa ahorraría ~20-40 ms por minuto caminando: no se nota**; lo que sí se ve son los
   tesoros dos veces.
5. Lo siguiente: **seis repartidores de trabajo de fondo con presupuesto propio** (8 + 8 + 3 + 3 + 3 ms: abrir
   Rutas da cuadros de 11 ms) y **memoria que nunca baja** (91 MB tras abrir el mapa y la Enciclopedia; 18 MB son
   solo de la Enciclopedia cerrada). Mazmorra, banda, combate, cambiar de zona y el reloj de Alfa están bien.

## 2. Hallazgos, por lo que se nota

### H1 · Senderos entra de golpe: 24-31 ms y 11 MB en un cuadro (idea C)

- **Qué nota el jugador hoy:** un saltito a los ~13 s de entrar (en cuanto se va la intro) y otro cada vez que
  llega a otro continente (barco, zepelín, portal). Además, 4,6-5,5 MB vivos por continente aunque solo recorras
  una zona.
- **Evidencia:**
  - `analisis156_rendimiento_entrada_tiempo.lua` (primeros 30 s a 60 fps): peor cuadro de la entrada **30,6 ms a
    los 13,43 s** (`Nav/Arrow.lua:2884` pide el camino → `Senderos.lua` `Se.Cargar` → `LoadAddOn
    ("Alfa_Senderos_Kalimdor")`); la intro termina a los 12,82 s (R4 de la 1.5.6 lo movió de encima de la intro a
    justo después). `analisis156_rendimiento_tirones.lua`: `reloj Alfa\Viaje\Senderos.lua:90` **24,7-27,9 ms**,
    11 063 KB.
  - `analisis156_rendimiento_paquetes.lua`: Kalimdor 27 ms y 5 467 KB vivos; Este 22 ms y 4 575 KB vivos.
  - `analisis157_rendimiento_senderos.lua` (archivo por archivo): Kalimdor `Mapa1_1..4` **5,2-7,9 ms** y 1,1-1,5 MB
    vivos cada uno; Este `Mapa0_1..3` 6,4-7,6 ms y `Mapa0_4` 1,1 ms (209 KB). Cada archivo es una franja de filas
    de pedazos de 533 yd (Kalimdor 0-25 / 25-34 / 34-42 / 42-55; Este 20-33 / 33-46 / 46-55 / 55-61; los escribe
    `tools/senderos_empacar.py` `escribir`, ordenados por fila, ~1,5 MB por archivo).
  - Qué franjas toca una búsqueda (espía en `AlfaSenderos.Agregar`): de **96 búsquedas** (12 viajes entre pueblos
    con vuelo de 1,1 a 3,2 km y 84 caminatas de misión de 600 yd), **65 leyeron de un solo archivo, 8 de dos y
    ninguna de tres**; las otras 23 ya tenían sus pedazos leídos. De los 12 viajes largos, 9 caben en una franja;
    los 3 que cruzan (Encrucijada↔Cima del Trueno, Cima del Trueno↔Mojache, Encrucijada↔Brackenwall) cruzan la fila
    34 de Kalimdor.
- **Propuesta:**
  1. `tools/senderos_empacar.py`: cada franja como su propio paquete a pedido (`Alfa_Senderos_Kalimdor_1..4`,
     `Alfa_Senderos_Este_1..3`, juntando los 209 KB del cuarto con el tercero) y un índice chico con las filas de
     cada uno (`Se.PARTES[mapa] = { { addon, filaDesde, filaHasta }, ... }`, generado en el motor). Zephras se
     queda como está (183 KB).
  2. `motor/Alfa/Viaje/Senderos.lua`: `Se.Cargar(mapa)` carga primero **la parte de tu fila**; `leer()` ya no marca
     `abiertos[id] = false` cuando el pedazo es de una parte sin cargar: la pide (fuera de combate, una parte por
     cuadro) y la búsqueda devuelve «buscando» hasta el cuadro siguiente (la flecha ya sabe esperar:
     `V.SenderosPendiente`). Las demás partes no se precargan (o, si se quiere, una cada 2 s en `N.AlLibre`).
  3. Instalación: `tools/empaquetar.py` (`A_PEDIDO`), y las carpetas viejas `Alfa_Senderos_Este/_Kalimdor` las
     quita el instalador (como en la 1.5.0) o se conserva su nombre para la parte 1 (sin carpeta huérfana).
- **Cómo se nota después:** entrar y cruzar de continente sin saltito (meta en el banco: ninguna carga de Senderos
  > 10 ms; hoy 24-31 ms); 3-4 MB menos de memoria en una sesión que no sale de su región.
- **Esfuerzo:** M. **Riesgo:** medio (bordes entre franjas en el A*; la prueba compara caminos con todo cargado).
- **Pruebas que la cuidan:** `prueba_150_senderos` (su paso 2 «solo el paquete del continente, una vez» pasa a
  «solo la parte de tu fila»), `prueba_151_navegacion`, `prueba_155_*` de Senderos, `tools/senderos_revisar.py`, y una
  nueva `prueba_157_senderos`: los 12 viajes dan el mismo camino partido que entero, y ningún cuadro carga más de
  una parte.

### H2 · Las cargas del primer minuto pueden ir bajo la pantalla de carga

- **Qué nota el jugador hoy:** en el primer minuto, además de H1, tres saltitos de 8-15 ms, y uno de 16-26 ms la
  primera vez que abre la Enciclopedia o 1,5 s después del primer globo de un objeto.
- **Evidencia** (`analisis156_rendimiento_tirones.lua` y `..._entrada_tiempo.lua`, banco fiel):
  - 1,0-1,1 s: `Alfa_Mundo\Entradas.lua:178/271` arma las salidas de zona y carga `Alfa_Viajes`: **8,0-9,0 ms**
    (y `Viaje\Datos.lua:371` 8,7 ms en el cuadro de al lado).
  - 3 s: el tramo de la guía (`Alfa_Guias_Horda_2`, 2 ms).
  - 5 s: `Alfa_Rutas\Motor.lua:836` carga `Alfa_Datos`: **14,2-15,4 ms**, 5,2 MB asignados.
  - ~13 s: Senderos (H1), 24-31 ms.
  - Primer globo de objeto + 1,5 s (`GloboOrigen.lua`, A1 de la 1.5.6) o abrir la Enciclopedia:
    `Alfa_Enciclopedia\Base.lua:98` carga `Alfa_Datos_Objetos`: **16-26 ms**, 4,6-5,6 MB.
  - Todo eso se movió a propósito después de entrar: `Motor.lua:807-809` («lo decidió el coordinador: es el precio
    de tener la guía lista»), `Senderos.lua` `ESPERA_ENTRAR = 8`, y `prueba_150_carga_entrada` (topes 734 ms y
    56 360 KB) cuida que entrar no pese más.
  - En cambio, lo que corre al entrar (`PLAYER_LOGIN` + `PLAYER_ENTERING_WORLD`) **ya va bajo la pantalla de carga**
    y nadie lo ve: 25-27 ms en total (`analisis157_rendimiento_modulos.lua`; el que más, Comodidades 4,3 ms).
- **Propuesta:** en el primer `PLAYER_ENTERING_WORLD` (entrar o `/reload`, fuera de combate) cargar de una vez
  `Alfa_Viajes`, el tramo de la guía, `Alfa_Datos`, `Alfa_Datos_Objetos` y (con H1) la parte de Senderos de tu
  fila; y al cambiar de continente con pantalla de carga, la parte nueva en ese `PLAYER_ENTERING_WORLD`. Suma ~35-45
  ms en el banco (3 + 2 + 15 + 15 + 7) a una pantalla de carga de varios segundos (~1 %). Un solo lugar para
  esto: `N.EnPantallaDeCarga(fn)` en `Alfa_Nucleo/Momentos.lua` (ya sigue `LOADING_SCREEN_ENABLED/DISABLED`), que
  usan `Rutas/Motor.lua` (`ElegirPorTi`), `Enciclopedia/GloboOrigen.lua` (`Go.PedirDatos`), `Mundo/Entradas.lua`,
  `motor/Alfa/Viaje/Datos.lua` y `Senderos.lua` (`precargar`). En combate (un `/reload` en pelea) sigue el camino de
  hoy.
- **Cómo se nota después:** en los primeros 30 s, de 9 cuadros de 8 ms o más (uno de 31 ms) a 1-2 (los del reloj
  de Alfa en el primer segundo, ~8-9 ms, `Nucleo/Reloj.lua:201`); abrir la Enciclopedia por primera vez sin el
  cuadro de 26 ms. Costo: +2,8 MB vivos desde que entras (hoy llegan con el
  primer globo de objeto, que en la práctica es en el primer minuto).
- **Esfuerzo:** S. **Riesgo:** bajo; **decisión de Toxic** (cambia la regla de la 1.4.6/1.5.6 y los topes de
  `prueba_150_carga_entrada`: +~5,5 MB). Verificar en el juego que `PLAYER_ENTERING_WORLD` llega con la pantalla
  de carga aún puesta (`medidas.carga/arranque` de `/alfa rendimiento`, antes y después).
- **Pruebas:** `prueba_150_carga_entrada` (topes nuevos), `analisis156_rendimiento_entrada_tiempo.lua` (meta: 0
  cuadros ≥ 8 ms en 30 s), `prueba_156_datos` (A1: el globo sigue diciendo «de dónde sale»), `prueba_150_senderos`
  paso 5b.

### H3 · Seis repartidores de trabajo de fondo, cada uno con su presupuesto

- **Qué nota el jugador hoy:** al abrir Rutas, la Enciclopedia o cuando la flecha busca un camino largo, cuadros de
  10-16 ms (el juego baja de 60 a ~40 fps mientras dura). Si coinciden, se suman.
- **Evidencia:** `Alfa_Nucleo/Reloj.lua:356-373` dice que todo el trabajo por partes comparte `N.Tarea` (8 ms por
  cuadro «entre todos»: «las tareas de Rutas y de Comercio… ahora comparten uno solo»), pero solo lo usan 8 archivos
  (Enciclopedia/Base, Mundo/MisionesColor/Peligros/Servicios, DatosPropios, Mapas, Nucleo, Recolección/MapaMundo).
  Con reloj propio: `Alfa_Rutas/Tareas.lua:21` **8 ms**, `motor/Alfa/Viaje/Senderos.lua:54` 3 ms,
  `Alfa_Comercio/Precios.lua:142` 3 ms, `Alfa_Mundo/Entradas.lua:40` 3 ms, y las corrutinas de `Viaje/Datos.lua` y
  `Recoleccion/Ruta.lua`. En el peor caso, **25 ms de trabajo de fondo en un cuadro**. Medido:
  - Abrir Rutas: `OnUpdate Alfa_Rutas\Tareas.lua:42` **11,0-11,1 ms** y `Pagina.lua:239` 11,0-11,6 ms
    (`analisis156_rendimiento_tirones.lua`, con y sin el arreglo de H6).
  - Senderos al entrar: pedazos del A* de **8,5-13,5 ms** con presupuesto de 3 (`entrada_tiempo`, 13,45-13,50 s);
    de promedio 3,6 ms (`quieto`: 215 ms en 60 pedazos). Lo que se pasa es leer un pedazo nuevo del mapa a mitad de
    la búsqueda (`leer`: base64 de 4 096 celdas, 21 textos de 200 letras y sus registros) sin mirar el reloj.
  - Enciclopedia: pasos de 8,1-16 ms (`Base.lua:98`; un paso solo no se parte).
- **Propuesta:** `Rutas/Tareas.lua` (`ceder`), `Senderos.lua` (`cederSiToca`), `Precios.lua`, `Entradas.lua`,
  `Viaje/Datos.lua` y `Recoleccion/Ruta.lua` preguntan a `N.Tarea.Abrir/Sigue/Cerrar` (lo del motor, por
  `rawget(_G, "AlfaNucleo")` en el momento, como ya hacen otros). En Senderos, leer un pedazo nuevo cuenta: si ya se
  gastó la mitad del presupuesto, cede antes de leerlo.
- **Cómo se nota después:** ningún cuadro con más de ~9 ms de trabajo de fondo de Alfa, aunque coincidan la
  Enciclopedia, Rutas y la flecha (meta: `abrir:rutas` sin llamadas ≥ 8 ms; pedazos de Senderos ≤ 5 ms en el banco
  fiel).
- **Esfuerzo:** S-M. **Riesgo:** bajo (las tareas tardan un poco más cuando coinciden).
- **Pruebas:** `prueba_150_rendimiento_paginas`, `prueba_156_datos` (pasos de la Enciclopedia), `prueba_150_senderos`
  (`peorPedazo`), las de Comercio (poda de precios), `analisis156_rendimiento_tirones.lua`.

### H4 · Idea B: lo que se compila al entrar (y por qué conviene «código diferido»)

- **Qué nota el jugador hoy:** la parte de Alfa en la pantalla de carga **al entrar y en cada `/reload`** (los addons
  no se vuelven a cargar en las pantallas de carga de mazmorras o portales: el «35-55 ms menos en cada pantalla de
  carga» del plan 1.5.6 era solo para entrar y `/reload`). Y la memoria: 24,3 MB vivos solo de cargar.
- **Evidencia:**
  - Compilar (`loadstring` de lupa, el mínimo de 3 vueltas) cada archivo de cada `.toc` sin `LoadOnDemand`:
    **11 066 KB de Lua, 360 ms** (1.5.6: 10 773 KB). Correr los archivos: 38-60 ms (`perfil.py`, «CARGA de
    archivos»). Lo guardado: ~16 ms (1.5.6).
  - `analisis157_rendimiento_modulos.lua` (carga cada módulo en el orden del juego, sobre el motor y el núcleo; dos
    corridas): **391-395 ms** y **19,4 MB vivos** (más la base: 5,4 MB). Por módulo (ms leer+compilar+correr /
    MB vivos): Rutas 63-67 / 3,3 · Manada 31-32 / 1,5 · Mundo 31-32 / 1,4 · Bienvenida 27-30 / 1,6 · Comodidades 27
    / 1,3 · Lya 23-26 / 1,4 · Mazmorras 21-27 / 1,1 · Pesca 20-22 / 1,0 (22 marcos al cargar) · Comercio 21 / 0,9 ·
    Bolsas 20-22 / 1,1 · Enciclopedia 17-19 / 0,9 · Inicio 18 / 0,9 · Combate 15-17 / 0,8 · Builds 14-15 / 1,0 ·
    Recolección 13 / 0,7 · Curación 12-13 / 0,6 · Vista 4-6 / 0,2.
  - Lo que de verdad no se usa hasta tocarlo (leyendo cada archivo: comandos, eventos, páginas, globos, atajos):

    | Grupo | KB | Se usa al… | Se queda al entrar (talón) |
    |---|---|---|---|
    | Enciclopedia: Ventana, Fichas, Catálogo, Colección, Cuadro, Origen, Índices, Nombres | ~290 | abrirla, «Buscar en todo Alfa», Guíame | Pagina (página, comandos, API), Datos (`Lk.Sources` del globo), GloboOrigen, Legado, Blanco |
    | Dos pantallas: Escritorio, Paneles, Editor, Asistente, Auto, Fondo | ~190 | `/alfa pantallas`, o al entrar si ya lo usas | EscritorioPagina, EscritorioReparar |
    | Bienvenida: Asistente, Pasos, Perfiles, Diagnóstico, Reporte, Acomodar, Teclas | ~220 | la configuración pendiente, sus comandos y páginas | sus comandos y páginas |
    | Rutas: Oficios* (147), Conseguir + Vista (82), Planes + Vista + Página (89), Biblioteca/Asistente/Árbol/Misiones (79), Cerrar todo/Restablecer/Recoger (53) | ~450 | su página o comando | lo que registra cada uno |
    | Pesca (vistas): Ventana, Diario, Pescador, Estadísticas, Sesiones, Cocina, Guía, Metas, Aquí | ~110 | abrir Pesca | Pesca, Equipo, Pelear, Cocina, Jauría, Temporada |
    | Builds: el árbol y las clases que no son la tuya | ~100 | abrir Talentos | tu clase |
    | Lya: LoreMas, Saberes, Lore, LoreMisiones (datos) | ~100 | lo primero que platica de lore | — |

    Total **~1,5 MB (13 %)**. Curación no es candidata: viene prendida de fábrica y sus marcos seguros se arman
    fuera de combate al entrar.
  - **Dos maneras de diferir** (`diferido.py` en mi carpeta: 12 archivos, 722 KB): compilar como código **23,1 ms**;
    el mismo texto dentro de un texto largo (`[==[ … ]==]`) **3,1 ms (14 %)**; vivo, el texto ocupa su tamaño y lo
    compilado ~2,3 veces (Ventana: 71 KB → 180 KB). `loadstring` existe en el cliente (lo usa
    `Blizzard_SharedXML/Dump.lua:463`).
    - (a) Paquetes a pedido (O72/O73 como se pensaron): carpetas y `.toc` nuevos, instalador, `LoadAddOn` y las
      40+ pruebas que leen esos módulos al entrar; el costo de compilar se mueve al primer uso (un cuadro de 7-17 ms).
    - (b) **Código diferido**: `tools/build.py` mete los archivos elegidos como texto en el mismo addon
      (`Diferidos.lua` al final de su `.toc`) y `N.CargarDiferido(addon, grupo)` los compila con
      `loadstring(texto, "@Alfa_X\\Archivo.lua")` (los errores siguen con su archivo y su línea) al primer uso o en
      un rato libre. Nada cambia para el instalador (el `.toc` lo sigue armando el build).
  - Lo caro en las dos es lo mismo: los talones. Los archivos «puros» se capturan al cargar desde otros archivos del
    mismo módulo (`local V, Cat = M.V, M.Cat`): `M.F` en 5 lugares, `M.Cat` en 4, `M.Plan` en 4, `M.Escritorio` en
    7. Regla para que no se rompa: el archivo diferido reusa su tabla (`local Cat = M.Cat or {}`) y el cargador la
    crea antes con un `__index` que carga el grupo la primera vez que alguien la usa (las capturas siguen
    valiendo). Lo que registra eventos, comandos o páginas al cargar se parte a mano (talón + cuerpo).
- **Propuesta:** (1) **medir el compilar** en `prueba.py` (una línea «COMPILAR al entrar: X KB, Y ms» con trinquete,
  `tools/compilar.py`; hoy nadie lo mide: la «lectura al entrar» de `perfil.py` es solo correr); (2) **quitar
  comentarios y sangría en el zip** (`tools/empaquetar.py`; H3b de la 1.5.6, no se hizo): -26 % de bytes, -9 % de
  compilar, dejando la licencia y los saltos de línea; (3) **código diferido** en dos fases: primero Enciclopedia,
  Builds y Lya (datos, casi sin talones), luego Rutas, Bienvenida, Dos pantallas y Pesca. Un guardián
  `tools/diferidos.py` en `prueba.py`: falla si un archivo diferido registra algo al cargar o si otro captura algo
  que el cargador no creó.
- **Cómo se nota después:** ~-45 ms de compilar (banco) y -1,9 MB vivos con la fase 1+2; con los comentarios fuera,
  ~-70 ms (-18 % de la parte de Alfa) en cada entrada y `/reload`. En el juego no cambia nada más: es pantalla de
  carga y memoria. Conviene después de H1-H3 y con el número real de `medidas.carga` en la mano (si Alfa tarda 150
  ms de verdad, -18 % son ~27 ms).
- **Esfuerzo:** (1) S, (2) S, (3) fase 1 M, completa L. **Riesgo:** (1)(2) bajo (probar el zip con `humo.py`);
  (3) medio: un talón olvidado truena solo al usarlo (`prueba_botones` clica 1 226 botones y lo encontraría) y un
  aviso de «bloqueado» podría nombrar al addon del cargador.
- **Pruebas:** `prueba_botones.lua`, `humo.py`, `prueba_150_carga_entrada`, `revisar.py` (que compile también los
  textos diferidos), una nueva que dispare cada grupo diferido por su entrada (comando, página, atajo).

### H5 · La memoria nunca baja: 91 MB tras usar el mapa y la Enciclopedia

- **Qué nota el jugador hoy:** en la lista de memoria de addons, Alfa pasa de ~42 MB al entrar a ~91 MB después de
  abrir el mapa y la Enciclopedia una vez, y se queda ahí toda la sesión aunque las cierres. Más memoria viva = el
  recolector del juego recorre más cada ciclo.
- **Evidencia** (`analisis157_rendimiento_memoria.lua`, vivo tras dos recolecciones completas): al cargar 24,3 MB →
  al entrar 42,2 (+18: Senderos 5,5, Datos 2,6, Viajes, guía, rastreador) → a los 60 s 49,4 → abrir y cerrar Hoy
  52,6 → **mapa de Alfa +10,6 (cerrado: igual)** → **Enciclopedia +18,3 (cerrada: igual)**, de ellos 2,8 de
  `Alfa_Datos_Objetos` → Bolsas +3,3 → Manada +5,3 → **5 min con todo cerrado: 91,3 MB**. El banco no reparte la
  memoria por addon; el juego sí (`GetAddOnMemoryUsage`), pero `Medidas.lua` solo guarda el total a los 30 s.
- **Propuesta:** soltar lo que se rearma rápido tras ~5 min cerrado y fuera de combate: el catálogo de la
  Enciclopedia (con los índices hechos de la 1.5.6 se rearma en 46-48 cuadros, ~0,3 s: `docs/notas-1.5.6/datos.md`;
  `Enciclopedia/Catalogo.lua` + `Ventana.lua`, un `Cat.Soltar()`), los índices del mapa (`Mundo/Peligros.lua`,
  `Servicios.lua`, `MisionesColor.lua`) y lo armado por zona de Recolección de otras zonas
  (`Recoleccion/MapaMundo.lua`). Los paquetes de datos no se pueden descargar (se quedan). Y que
  `Alfa_Nucleo/Medidas.lua` guarde la memoria de los 5 addons de Alfa que más pesan, a los 30 s y al salir.
- **Cómo se nota después:** -15 a -25 MB tras usar el mapa y la Enciclopedia (meta en el banco: ≤ 65 MB a los 5 min
  con todo cerrado); reabrir la Enciclopedia después de un rato muestra «Preparando…» ~0,3 s.
- **Esfuerzo:** M. **Riesgo:** medio-bajo (estado de la ventana al reabrir: búsqueda, ficha elegida).
- **Pruebas:** `prueba_156_datos`, `prueba_150_enciclopedia*`, `prueba_137b/138_enciclopedia`, `prueba_156_mapa`,
  `analisis157_rendimiento_memoria.lua`.

### H6 · Medir bien: el banco se cobra su propia basura (y otras trampas de medida)

- **Qué pasa hoy:** no lo ve el jugador, pero decide qué se optimiza. Las cifras de basura del banco están infladas
  y la 1.5.6 persiguió algunas que no existían.
- **Evidencia:**
  - `tools/banco/mock.lua:116-124` (`correr`, todo script de marco: `OnUpdate`, `OnEvent`…) arma la clave
    (`script .. " " .. claveDe(fn)`, que llama `debug.getinfo` y junta textos) **después** de tomar la marca de
    memoria; `tools/banco/api.lua:454-456` igual para cada temporizador. Resultado: **~1,1 KB de basura cobrada a
    cada llamada** (2 025 KB en 1 800 `OnUpdate` de cualquier motor del minimapa, incluso el de Recolección
    apagado, que sale en la primera línea).
  - Con una copia parchada del banco (la clave antes de la marca; nada de `tools/` cambió): **BANDA 40 2 692 → 839
    KB**, **MAZMORRA 60 s 1 389 → 960 KB**, ráfaga de `UNIT_AURA` 490 → 190 KB, **la flecha 2 028 → 1-65 KB/min**,
    los pines del minimapa 2 025 → 0. El «la flecha deja 1,35 MB/min» de la 1.5.6 (H9) era casi todo del banco.
  - `analisis156_rendimiento_quieto.lua:91` hace `RUN_TIMERS(1) NOW = NOW - 1`: el reloj de Alfa corre sus tareas
    cada segundo (`lya.logros`, «cada 120 s», 60 veces por minuto): su «N.Reloj 1,6 MB/min» es de la escena; al paso
    de verdad el reloj deja 195 KB/min (`perfil.py`).
  - `perfil.py` en `MAZMORRA 60 s` mide una cuenta nueva: la mitad de su basura (516 de 960 KB) son los relojes del
    asistente de la primera vez (`Bienvenida/Asistente.lua:54` y `:1212`), que no corren en una cuenta ya
    configurada.
  - El compilar al entrar no lo mide nadie (H4).
- **Propuesta:** `tools/banco/mock.lua` y `api.lua`: la clave antes de medir (y guardada por función); el envoltorio
  de `N.Evento` (`api.lua:788-792`) sin la tabla `{ fn(...) }` por llamada; `analisis156_rendimiento_quieto.lua`
  con `RELOJ_FIEL()` en vez de regresar `NOW`; `perfil.py` con una cuenta ya configurada para mazmorra y banda;
  `prueba.py` con la línea de compilar (H4).
- **Cómo se nota después:** las metas de basura de las próximas versiones apuntan a lo que existe (H8).
- **Esfuerzo:** S. **Riesgo:** ninguno para el jugador (solo herramientas); los números de basura de `perfil.py`
  bajan 30-70 %: anotar la base nueva.
- **Pruebas:** las que leen basura (`prueba_145_opt` y las de rendimiento) siguen pasando (solo bajan).

### H7 · Minimapa: tres motores — medido limpio, juntarlos no se nota; los tesoros dos veces sí

- **Qué nota el jugador hoy:** el mismo cofre puede salir dos veces en el minimapa y en el mapa del juego (uno de
  Recolección y otro de «raros y tesoros vistos» de N.Pines: L5 de `docs/notas-1.5.6/mapa.md`), con tamaños y reglas
  distintos. Del rendimiento, nada que se sienta.
- **Evidencia** (`analisis157_rendimiento_minimapa.lua`, Durotar, 60 s a 30 cuadros por segundo —los motores dibujan
  a lo más 30 o 15 veces por segundo, como en el juego a 60—, sin la basura del perfilador de H6):
  - Quieto: **los tres dormidos** (0 llamadas).
  - Caminando con la guía: Pines (capas de N.Pines) **42-46 ms/min y 0 KB**; Recolección **20-23 ms/min y 0 KB
    sin un solo nodo cerca** (el banco no tiene nodos aprendidos y la base no se carga hasta abrir el mapa);
    LineaJuego (la ruta) **35-55 ms/min y 208-582 KB/min**; los tres: **85-124 ms/min = 0,05-0,07 ms por cuadro**.
  - Con «nodos en el minimapa» apagado, su motor se despierta igual 1 560 veces por minuto (cada
    `PLAYER_STARTED_MOVING`) para no hacer nada: 2,4-3 ms/min.
  - Posición: 6 037 preguntas del mundo en 7 200 cuadros (0,84 por cuadro): el caché de la 1.5.6 (R8) funciona.
  - Con el `FIRE` del banco (`FIRE_BANCO=1`), cada motor sale con 2 025 KB/min: es el perfilador (H6).
- **Propuesta, de lo barato a lo caro:**
  - (a) **Tesoros una vez** sin juntar motores: `Recoleccion/Minimapa.lua` (y `Mapa.lua`) no dibujan un tesoro si
    N.Pines tiene uno a menos de 30 yd en una capa que lo cubre; `Mundo/Pines.lua` expone `Pn.Cubre(c, wx, wy,
    radio)` sobre sus celdas de 500 yd (`indiceMini`) con la regla `CUBRE` que ya existe para los muelles. S.
  - (b) **Recolección duerme sin nada cerca:** si la última búsqueda no trajo candidatos y no te has movido un cuarto
    del alcance, no redibuja (hoy 30 veces por segundo para nada); con el minimapa apagado, los eventos no lo
    despiertan. S.
  - (c) **LineaJuego sin basura:** `recolorear()` (6 `pcall(K.Color)` y un `pairs` en cada redibujo,
    `LineaJuego.lua:141`) solo al cambiar de estilo o de ajuste. S.
  - (d) Opcional, un solo motor: Recolección publica sus tipos como capas de N.Pines (`minimapa = true`, su aspecto
    con `Pn.Vestir`) y LineaJuego dibuja desde el mismo `dibujarMini`: se ahorrarían ~20-40 ms por minuto caminando
    (el costo de Recolección sin nada que dibujar), 2 marcos `OnUpdate`, 2 vigías de 0,5 s y 15 registros de eventos.
    No se siente (≤ 0,7 ms por segundo caminando) y toca el aspecto, el globo y el clic de los nodos. M-L.
- **Cómo se nota después:** (a) un cofre, un ícono; (b)(c) la mitad del trabajo del minimapa caminando, sin basura.
- **Riesgo:** (a)(b)(c) bajo; (d) medio.
- **Pruebas:** `prueba_156_mapa` (14 pasos), `prueba_151_mapa*`, `prueba_147/150_recoleccion`,
  `analisis156_economia-mundo_recoleccion_*`, `analisis157_rendimiento_minimapa.lua` (meta: LineaJuego ≤ 50 KB/min
  caminando; Recolección 0 llamadas sin nodos cerca).

### H8 · Basura y tirones jugando una hora, en mazmorra y en banda: ya no son un problema

- **Qué nota el jugador hoy:** nada que se pueda atribuir a Alfa (con las cifras limpias de H6).
- **Evidencia** (banco, al paso de verdad o con el perfilador limpio):
  - Reloj de Alfa sin hacer nada: 3,0-3,3 ms y 195 KB por minuto (`perfil.py`).
  - Caminando con la guía: la flecha 70-100 ms/min y 1-65 KB/min; minimapa H7; búsquedas de Senderos: ~63 KB por
    pedazo de 3 ms (una búsqueda larga de 60 pedazos deja 3,8 MB en ~1 s de juego; casi todo es leer pedazos del
    mapa, `Senderos.lua` `leer`).
  - Pelea: 0,36-0,5 MB/min y 85-92 ms/min (`quieto`, minuto «pelea»).
  - Mazmorra 60 s: 19-22 ms y 960 KB (la mitad, el asistente de la cuenta nueva: H6). Banda de 40, 20 s: 19,6-23,4 ms
    y 839 KB; lo más grande, `ENCOUNTER_END` (`Mazmorras/Datos.lua:1836`) 2,4 ms. **0 llamadas ≥ 8 ms** en pelear,
    vencer al jefe (1,6 ms: R3 de la 1.5.6 bajó los 22 ms) y saquear.
  - Un día de juego (`analisis156_rendimiento_dia.lua`, `prueba_140_dia`): una sola llamada ≥ 16 ms,
    `PLAYER_LOGIN` 25,5 ms (bajo la pantalla de carga); 0 congelones de datos (1.5.6 R1 funcionó).
  - Una hora de misiones: ~0,3-0,7 MB/min de basura de Alfa (20-40 MB por hora) más las búsquedas: decenas de KB por
    segundo, nada para el recolector del juego.
  - Mapa de Alfa abierto la primera vez en una cuenta que no lo usaba: 15,9-16,6 MB/min y 0,3-0,5 ms por cuadro
    mientras se arman sus índices (`Peligros.lua:205`, `Servicios.lua:248`, `MisionesColor.lua:151`, un paso por
    segundo, más de 60 s).
- **Propuesta (chicas, si sobra tiempo):** `Lya/Logros.lua:115` (`lya.logros` cada 2 min arma todos sus textos: 86
  KB por vez; ya estaba en la 1.5.6); `Senderos.lua` `leer` sin los 21 textos intermedios por pedazo; los índices del
  mapa con el presupuesto de `N.Tarea` cada cuadro mientras el mapa está abierto (que terminen en segundos, no en
  más de un minuto). S cada una.
- **Riesgo:** bajo.

## 3. Lo que está bien (no tocar)

- **Combate, mazmorra y banda de 40:** sin llamadas de 8 ms o más; Curación atiende 1 643 eventos en 20 s con 2,2 ms;
  su basura real es casi cero (los 50 KB que salen son el envoltorio del banco).
- **Cambiar de zona** (piedra, portal): la llamada más larga 5-6 ms.
- **Lo que corre al entrar** (`PLAYER_LOGIN` + `PLAYER_ENTERING_WORLD`): 25-27 ms en total, bajo la pantalla de carga.
- **El caché de posición** (R8 de la 1.5.6): 0,84 preguntas al juego por cuadro caminando.
- **Pines y Recolección en el minimapa:** 0 KB de basura por dibujo y dormidos cuando estás quieto.
- **Los índices de datos hechos en casa** (1.5.6): «índices armados en el juego: 0» en toda la sesión.
- **Los textos en inglés fuera de cada módulo** (el build deja `Textos.lua` de 1-5 KB y el inglés en `Alfa_Ingles`).
- **Lo guardado con techo:** `memoria.py` 0 claves sobre su techo (1 029 + 259 + 45 KB).
- **Vencer a un jefe:** 1,6 ms (antes 22 ms).

## 4. Para repartir

| Propuesta | Archivos que toca |
|---|---|
| H1 Senderos por franjas | `tools/senderos_empacar.py`, `tools/senderos.py`, `motor/Alfa/Viaje/Senderos.lua`, índice nuevo en `motor/Alfa/Viaje/` (+ `motor/Alfa/Alfa.toc`), `src/Alfa_Senderos_*` (regenerados), `tools/empaquetar.py`, `src/Alfa_Nucleo/Viejas.lua` o el instalador (carpetas viejas), `tools/banco/prueba_150_senderos.lua` + `prueba_157_senderos.lua` |
| H2 Cargas bajo la pantalla de carga | `src/Alfa_Nucleo/Momentos.lua`, `src/Alfa_Rutas/Motor.lua`, `src/Alfa_Enciclopedia/GloboOrigen.lua`, `src/Alfa_Mundo/Entradas.lua`, `motor/Alfa/Viaje/Datos.lua`, `motor/Alfa/Viaje/Senderos.lua` (`precargar`), `tools/banco/prueba_150_carga_entrada.lua` |
| H3 Un solo presupuesto | `src/Alfa_Rutas/Tareas.lua`, `motor/Alfa/Viaje/Senderos.lua`, `src/Alfa_Comercio/Precios.lua`, `src/Alfa_Mundo/Entradas.lua`, `motor/Alfa/Viaje/Datos.lua`, `src/Alfa_Recoleccion/Ruta.lua`, `src/Alfa_Nucleo/Reloj.lua` (solo si hace falta API) |
| H4 Compilar menos | `tools/build.py`, `tools/empaquetar.py`, `tools/prueba.py`, nuevos `tools/compilar.py` y `tools/diferidos.py`, `tools/revisar.py`, nuevo `src/Alfa_Nucleo/Diferido.lua` (+ su `.toc`), y los talones: `src/Alfa_Enciclopedia/*`, `src/Alfa_Builds/*`, `src/Alfa_Lya/Lore*.lua`, `Saberes.lua`, luego `src/Alfa_Rutas/Oficios*`, `Conseguir`, `Planes`, `Biblioteca`…, `src/Alfa_Bienvenida/Escritorio*`, `Asistente`, `Perfiles`…, `src/Alfa_Pesca/` (vistas) |
| H5 Soltar memoria | `src/Alfa_Enciclopedia/Catalogo.lua`, `Ventana.lua`, `src/Alfa_Mundo/Peligros.lua`, `Servicios.lua`, `MisionesColor.lua`, `src/Alfa_Recoleccion/MapaMundo.lua`, `src/Alfa_Nucleo/Medidas.lua` |
| H6 Medir bien | `tools/banco/mock.lua`, `tools/banco/api.lua`, `tools/banco/analisis156_rendimiento_quieto.lua`, `tools/banco/perfil.lua`/`tools/perfil.py`, `tools/prueba.py` (con H4) |
| H7 Minimapa | `src/Alfa_Recoleccion/Minimapa.lua`, `Mapa.lua`, `src/Alfa_Mundo/Pines.lua` (`Pn.Cubre`), `src/Alfa_Mundo/LineaJuego.lua`; (d) además `src/Alfa_Recoleccion/Pines.lua`, `Nodos.lua` |
| H8 Basura chica | `src/Alfa_Lya/Logros.lua`, `motor/Alfa/Viaje/Senderos.lua` (`leer`), `src/Alfa_Mundo/Peligros.lua`, `Servicios.lua`, `MisionesColor.lua` |

**Choques:** `Senderos.lua` está en H1, H2, H3 y H8 → un solo equipo («navegación»). `Entradas.lua` en H2 y H3 →
el mismo equipo de H2. `Peligros/Servicios/MisionesColor.lua` en H5 y H8 → un solo equipo («mapa»). `prueba.py` en
H4 y H6 → el de herramientas. `Enciclopedia/*` en H4 y H5 → hacer H5 antes que el diferido de la Enciclopedia, o el
mismo equipo.

**Orden sugerido:** H6 (un día, cambia las metas) → H1 + H3 (navegación) y H2 (decisión de Toxic) → H7 (a-c) y H5 →
H4 (con `medidas.carga` real de Toxic) → H8.

## 5. Escenas y cómo se repiten

Todas con `ALFA_DIST=dist157-rendimiento python -I tools/escena.py <escena>` salvo donde se dice:
- `analisis157_rendimiento_modulos.lua` — cada módulo al cargar (ms, KB, MB vivos, marcos), su entrar y sus primeros
  60 s. Necesita entrar solo con la base: `ALFA_DIST=… python -I -c "import sys; sys.path.insert(0,'tools');
  import prueba; s,_=prueba.correr('analisis157_rendimiento_modulos.lua', modulos='Alfa,Alfa_Idioma,Alfa_Nucleo');
  print('\n'.join(s))"`.
- `analisis157_rendimiento_senderos.lua` — cada archivo de Senderos aparte y qué franjas toca cada búsqueda (sin
  `BANCO_FIEL`: con el reloj de verdad el A* del banco no termina las búsquedas largas).
- `analisis157_rendimiento_minimapa.lua` — los tres motores del minimapa por minuto, sin la basura del perfilador
  (`FIRE_BANCO=1` para ver la del banco).
- `analisis157_rendimiento_memoria.lua` — la memoria viva paso a paso y lo que queda al cerrar.
- De la 1.5.6, corridas otra vez sobre la 1.5.6: `analisis156_rendimiento_entrada_tiempo/tirones/quieto/paquetes/
  dia/posicion.lua` y `tools/perfil.py`.
- Fuera del repositorio (en mi carpeta de trabajo, ~60 líneas cada uno, para quien haga H4/H6): compilar cada `.toc`
  con lupa (KB y ms por addon y por archivo), comparar compilar código contra texto, y la copia del banco con la
  clave del perfil antes de medir (dos cambios: `mock.lua` `correr` y `api.lua` `RUN_TIMERS`).
