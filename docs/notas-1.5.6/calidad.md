# 1.5.6 — Equipo 8 («calidad»)

Puntos del plan: R8, C1, B5, N9, C2, C3, C4, C5, R4, R7, R10. Prueba: `tools/banco/prueba_156_calidad.lua`
(falla con HEAD en 7 de sus 10 pasos: `tools/falla_antes.py`) y el guardián `tools/banco/prueba_156_recursos.lua`.
Armado y probado en `dist156-calidad` y `dist156-calidad2`.

## R8 · `N.MiPosicion()`: tu posición, una pregunta por cuadro (para el equipo 2)

- `N.MiPosicion()` → `mapa, x, y` (0-100, tu mejor mapa) | nil.
- `N.MiPosicionMundo()` → `continente, wx, wy` (yardas del mundo; wx al norte, wy al oeste) | nil.
- `N.PreguntasPosicion()` → `mapa, mundo`: cuántas veces se le preguntó de verdad al juego.
- Archivo nuevo `src/Alfa_Nucleo/Posicion.lua` (en `Alfa_Nucleo.toc` tras `Unidades.lua`); el caché vive en
  `motor/Alfa/Base/Cliente.lua` (`Cl.MiPosicion`, `Cl.MiPosicionMundo`, `Cl.OlvidarPosicion`, que se llama al
  cambiar de zona).
- La primera pregunta de cada cuadro va al juego (`GetTime()` no cambia dentro de un cuadro) y las demás leen lo
  guardado: cero tablas nuevas. Afuera de instancias, la del mundo sale de `UnitPosition` (cuatro números, sin
  tabla ni mapa); adentro, del mapa como antes.
- **Ya lo usan todos sin cambiar nada:** `N.Cliente.PosicionUnidad("player")`, `Cl.PosicionEnMapa()` y
  `Cl.PosicionJugador()` pasan por el caché; eso cubre la flecha y el Viaje (`P.Mundo(nil)`), los avisos de barco
  (`Nav/Alerts.lua`), `/alfa` viaje (`Viaje/Comando.lua`), Pines, Minimapa, LineaJuego, Seguir y la Manada. Para
  código nuevo: `N.MiPosicion()`; para otra unidad (grupo, manada), `N.Cliente.PosicionUnidad(u)` (sin caché).
- **Banco:** las escenas mueven al jugador sin mover `NOW`, así que ahí todo sigue como antes **salvo con
  `BANCO_POSICION_CUADRO = true`** (global o variable de entorno; caché y `UnitPosition`). Quien mida preguntas por
  cuadro, que lo prenda y avance `NOW` en cada cuadro.
- **Antes → después** (`analisis156_rendimiento_posicion.lua`, `BANCO_POSICION_CUADRO=1`): `GetPlayerMapPosition`
  quieto 1,5 → **0,1** por cuadro, caminando 3,4 → **0,1** (lo que queda es la Manada preguntando por otros);
  `UnitPosition` ≤ 0,7 por cuadro. `analisis156_rendimiento_quieto.lua`: caminando, basura de Alfa 9,3 → **5,5
  MB/min**, la del banco (las tablas de `C_Map`, que en el juego son de verdad) 32 → **4,9 MB/min**, y Alfa
  173 → **52 ms/min**. Quieto, las tablas de `C_Map` 13,8 → 4,9 MB/min.

## B5 · El Discord del pie y el de «Acerca de»

`motor/Alfa/UI/Options.lua` (`O.MostrarDiscord`, al final): `SHOW_DISCORD` tiene oyente otra vez y enseña el enlace
en el cuadro para copiar del Kit (`K.Copiar`, ya seleccionado, «cópialo con Ctrl+C»). Nada se abre fuera del juego.
Lo usan el ícono del pie de todas las páginas (`Kit/Armazon.lua:1529`) y el enlace de «Acerca de» (`Options.lua:1010`).
`prueba_botones` ahora falla con cualquier `SHOW_*`/`TOGGLE_*` que se emita sin oyente.

## N9 · «Recargar» pregunta, y no sale en Hoy ni en las páginas de contenido

`Options.lua` (`renderFooter`, `O.PreguntarRecargar`): en Hoy, Planes, Aventura, Personaje, Mundo, Oficios y Manada
el pie lleva solo la versión con el Discord y «Cerrar» («Deshacer» sale solo un momento tras cambiar algo, como
siempre). «Restablecer página» y «Recargar» quedan en las páginas de Ajustes, y «Recargar» pregunta antes
(«¿Recargar la interfaz?»). La forma del pie se decide por la sección de la página (`sectionOf`).

## C2 · La caja negra

- `N.Intentar(clave, fn, ...)` (`motor/Alfa/Base/Base.lua`, publicada en N): devuelve lo mismo que `pcall`; si
  falla, anota en silencio (sin aviso, sin ventana, sin pasarlo al juego) clave, primera línea, versión, veces y
  dónde estabas. Nada de esto avisa en pelea.
- `src/Alfa_Nucleo/Errores.lua`: `N.AnotarSilencio`/`N.FallasEnSilencio` (últimas 20, `AlfaNucleoDB.errores.silencio`),
  los bloqueos **guardados** en `AlfaNucleoDB.errores.bloqueos` (últimos 20, con versión, `where` y si fue en pelea;
  antes 5 en memoria), `N.CajaNegraTexto()` (las tres listas para copiar). `/alfa errores` dice «N errores · N
  fallas en silencio · N bloqueos del juego», las explica y copia todo; «borrar» borra las tres.
- Mis `pcall` sueltos sobre piezas de Alfa pasaron a `B.Intentar` (27 en `motor/Alfa`: Alerts, Arrow, Toast,
  Options, Teclas, Viaje/Datos, Seguir, Senderos, Viaje). Los que envuelven funciones del juego quedan con `pcall`
  (marcados `-- trampa: ok`).
- `python -I tools/trampas.py --pcall` lista los de los demás (solo informa): **444 en `src/`**. Por carpeta:
  Núcleo 88, Rutas 53, Manada 41, Mazmorras 37, Lya 35, Bienvenida 32, Comercio 29, Comodidades 29, Mundo 23,
  Pesca 16, Bolsas 13, Inicio 12, Builds 10, Enciclopedia 9, Curación 7, Combate 5, Recolección 4, Vista 1 (la
  lista es amplia: cuenta también callbacks; el análisis contó 99 seguros).

## C1 · Botones que no hacen nada

- `tools/banco/prueba_botones.lua`: el detector ve también, **durante el clic**, `N.Emitir`/`AlfaBase.Emitir`,
  `N.PonerAjuste`, `N.Escribir`, `K.Anuncio`, `K.Copiar`, `K.PonerEscalaVentana`, la flecha (`AlfaViaje.Destino/
  Sostener/PonerGuia/Borrar/Empezar`), arrastrar (`StartMoving/StartSizing`), enlazar en el chat, `OpenWorldMap` y
  `Screenshot`. Un mudo se vuelve a probar como lo usa el jugador y, si responde, es «a propósito» sin lista:
  **ya elegido** (selector, pestaña o sección donde ya estás, estilo que ya tienes, fila elegida), **pide Mayús o
  Ctrl** (preguntó por la tecla), **otro clic** (Mayús/Ctrl, clic derecho), **se arrastra**, **deslizador**, **apagado**
  (fila de ajuste cuyo interruptor está en «no»).
- La cobertura: antes 810 botones y casi nada de Talentos (0), Bolsas (0), Bienvenida (0), Mazmorras (1), Mundo (2);
  el `yaVisto` marcaba al encolar y lo que no cabía en el tope de una página se perdía para todas. Ahora la clave
  es el marco **y** lo que muestra (el Kit reusa piezas) y se marca al probarlo; un clic que lleva a otra página no
  explora sus botones (esa página tiene su vuelta). **1 226 botones**: Talentos 22, Bolsas 43, Bienvenida 74,
  Mazmorras 11, Mundo 160, Pesca 160.
- **Antes → después:** 72 «SIN EFECTO» sin dueño → **65 a propósito** reconocidos solos + **23 claves** en
  `tools/botones.json` («sin efecto»: `{clave: razón}`), clave estable `carpeta/archivo | texto` (números como #).
  `tools/botones.py` compara: **un mudo nuevo hace fallar `prueba.py`**. `--aceptar` conserva las razones y pone
  «(sin revisar)» a lo nuevo. Ya no salen: Recalcular, Quiero unirme, Ver mi plan, la Guía de oficios, las cabeceras
  y los íconos de objeto.
- También aceptadas en el json (las destapó la cobertura nueva): sin nombre `Piel.lua | (sin ícono)`; vacíos sin
  salida «Todavía no tienes marcadores».
- `tools/prueba.py`: `prueba_botones.lua` tiene 600 s de tope (`TOPES_S`): con 1 226 botones y sus reintentos pasa
  de 3 minutos sola.

## C3 · Objetos de interfaz por addon

`tools/banco/prueba_156_recursos.lua` (la corre `prueba.py` con las demás): abre cada página y las ventanas grandes
tres veces y falla si un addon de Alfa llega al **80 %** de un tope que el cliente ya trae escrito (Frame 10 000,
FontString 5 000, Texture 40 000); dice el más alto en un `AVISO RECURSOS` y avisa (sin fallar) si la tercera vuelta
crece mucho. Hoy: **Alfa_Nucleo textos 66-68 %** (marcos 33 %, texturas 52 %).

## C4 · Revisores sin falsas alarmas, y pelea al azar

- `prueba_137b_bugs.lua`: `IsInInstance` fuera de la lista de sí/no secretos (la documentación no la marca con
  ningún `Secret*`): sus 5 «AVISO (otra área)» se van; su autoprueba sigue atrapando 3 (cambié el caso a
  `UnitOnTaxi`).
- `tools/trampas.py`: `tonumber(N.Leer(...))` ya no es trampa (N.Leer siempre da un valor, `tonumber(nil)` vale;
  lo que tronó fue un `tonumber()` sin nada): sus 10 aceptadas salen de `tools/trampas.json`. **15 → 0**.
- `BANCO_PELEA=azar` (`tools/banco/api.lua`, como `BANCO_SECRETOS=azar`, semilla `BANCO_SEMILLA`): el banco entra y
  sale de pelea solo en cada vuelta de `RUN_TIMERS`, encima de la pelea de la escena (la envuelve; en la de la
  escena no se mete; `PLAYER_REGEN_ENABLED` de la escena también la termina). Un error de Lua o un
  `ADDON_ACTION_BLOCKED` fallan; lo que la escena esperaba ver y Alfa dejó para después sale como
  `AVISO pelea al azar`. `prueba.py` corre `prueba_140_dia.lua` una tercera vez así: **508 entradas y salidas de
  pelea, 0 bloqueos, 0 errores** (1 aviso: la chatarra no se vende en pelea).

## C5 · Reloj fiel en el banco (opcional)

`tools/banco/api.lua`: `RELOJ_FIEL()` desde la escena o `BANCO_TEMPORIZADORES_REALES=1`: cada `C_Timer.After/
NewTimer/NewTicker(s, fn, veces)` espera sus segundos de `GetTime` y el reloj de Alfa anda con su `OnUpdate`
(`BANCO_RELOJ_REAL`). Lo mueven `TIEMPO_CORTO(s)` (lo más fiel) y `RUN_TIMERS(n)`. Lo que alguien guardó de
`C_Timer` antes de prenderlo también espera. De fábrica nada cambia.

## R4 · Los picos de la entrada, fuera de la intro

- `AlfaBase.HayAnimacion()` / `N.HayAnimacion()` (`Base/Varios.lua`): la intro, las notas de versión o un anuncio a
  la vista. `Senderos.lua`: la precarga del mapa a pie (y su carga a pedido) espera a que no haya animación (cada
  2 s, hasta 60 s tras entrar; luego carga igual).
- La búsqueda A*: un solo reloj por pedazo (`tPedazo`), cede también al leer una pieza del mapa (empezar), antes
  del bucle y al alisar (final), y mira el reloj cada 10 nodos (no 50). `Se.medidas.peorPedazo` y `cedidas`.
- **Antes → después** (`analisis156_rendimiento_entrada_tiempo.lua`): cuadros de 8 ms o más con la intro a la vista
  **3 → 0**; Senderos se carga a los 13,3 s (tras la intro) en vez de a los 8 s. El pedazo más largo de la búsqueda
  en el banco normal **4 ms** (presupuesto 3). Con `BANCO_FIEL` los pedazos siguen en 6-10 ms y todos ceden en el
  reloj del bucle: el banco fiel es más lento por nodo; R10 dirá el número del juego.
- **No se pudo:** partir la carga (5 MB de Lua en un `LoadAddOn`) sin cambiar el empaque (es la idea C, para la
  1.5.7). Y `Alfa_Datos` + `Guias.lua:524` en el mismo cuadro a los 5 s (21 ms): son del equipo 5 (abajo).

## R7 · La ventana de Alfa armada en un rato libre

`Options.lua` (`O.Prearmar`): a los 20 s de entrar, fuera de pelea y sin animación, en dos partes (el armazón; medio
segundo después, la página que abrirá primero: la última que viste o Hoy), oculta. Si la abres antes, se arma como
siempre. En el banco solo con `BANCO_PREARMAR = true`.
**Antes → después** (primer clic a Alfa, banco): **32-75 ms → 8-19 ms** (igual que el segundo clic), piezas nuevas
1 882 → 179, memoria 6,5 → 0,8 MB en ese cuadro.

## R10 · Medidas del juego real

`src/Alfa_Nucleo/Medidas.lua` (`N.Medidas`): un anillo de 10 entradas en `AlfaNucleoDB.medidas.entradas` (< 2 KB):
versión, fecha, ms de carga y de arranque (`AlfaBase.medidas`), memoria de Alfa a los 30 s, y del perfilador del
juego (`C_AddOnProfiler`, si responde) el momento más pesado de un addon de Alfa y cuántos cuadros pasaron de
5/10/50 ms, a los 30 s y al salir; el cuadro más cargado del trabajo de fondo (`N.Tarea.Medidas`). `/alfa
rendimiento` lo dice al final (por `B.AntesDeComando`, sin tocar `Perfiles.lua`).

## Pedidos del equipo 7 (por el coordinador)

- `motor/Alfa/UI/Options.lua`: fuera la pestaña «Mercaderes» de Comodidades (solo traía una copia de «Recordar al
  instructor», que sigue en Guía > Automático) y «Minimapa y coordenadas» pasa de pestaña a la primera sección de
  «Pantalla» (la redirección de `add()`: `tab = "Mapa"` → `Pantalla › Minimapa y coordenadas`). Comodidades: 7 → 6
  pestañas. `EN["Pantalla"] = "Screen"` en `Interfaz/TextosCalidad.lua` para que en inglés sea la misma pestaña
  que la del módulo. `prueba_132_ajustes.lua` (paso 4) revisa lo nuevo.
- `src/Alfa_Bolsas/Pagina.lua` (`controlPersonaje`): «Bolsas» y «Banco» de «Tus personajes» alternan: con la
  ventana ya abierta en ese personaje, el clic la cierra (antes no hacía nada). Salen de `tools/botones.json`.

- Buscador de Ajustes (`Options.lua`, `O.Search`): una **sección** que se llama como lo buscado también sube su grupo
  y sale en el título («minimapa» → «Comodidades · Pantalla › Minimapa y coordenadas»). `UI/BuscarAjustes.lua`: los
  sinónimos «mercaderes, comerciantes, vendedores…» (quien buscaba la pestaña llega a «Comerciantes y bolsas»).

## Pedidos del equipo 3 (por el coordinador)

- `tools/prueba.py` corre `tools/notas_version.py --revisar` y dice «NOTAS DE VERSIÓN: …» (falla si la versión de
  `tools/alfa.json` no trae su nota con su inglés).
- `tools/botones.json`: «Tu sesión» (`Alfa_Inicio/Inicio.lua`) aceptada como a propósito (solo muestra su globo).
- `prueba_botones.lua`: las animaciones del banco no corren (`mock.lua`: un grupo de animación es un comodín y
  `Play` no hace nada); ahora un clic que arranca una (`Play`/`Restart`, de los grupos de ahora en adelante y de
  los que ya cuelgan de un marco, como `g.Sale` del globo de Lya) cuenta como efecto. El «?» de Combate emite
  `ALFA_LYA_RESPUESTA`: lo ve el espía de `N.Emitir` durante el clic. También: `StartMoving/StartSizing` no se
  espiaban (la tabla `Frame` de `mock.lua` no es global: ahora se saca del `__index` de un marco).

## Pedidos del equipo 1 (por el coordinador)

- `Options.lua`: «Buscar en todo Alfa» tiene el grupo **«Objetos»** (`buscarObjetos` → `AlfaEnciclopedia.Resultados(
  "objeto", q, n)`; su ficha la abre `O.AbrirTodo` con `E.Abrir("item", id)`); `EN["Objetos"] = "Items"` en
  `TextosCalidad.lua`. En el banco sin nombres de objetos da 0 filas (como el de PNJ): revisar en el juego.
- **Búsquedas de Senderos al entrar** (`prueba_150_carga_entrada`, que imprime `SENDEROS:`): con el árbol de ahora,
  **2 búsquedas, 1 hallada, 32 350 nodos**, igual con mi `Senderos.lua` que con el de HEAD puesto en su lugar (mismo
  build, dos corridas cada uno): R4 no agrega búsquedas. Son las de siempre: la de la entrada (tope de 2 500 nodos,
  «despues») y la entera al pasar la entrada. Lo que subió contra HEAD (16 140 nodos) es la meta: el paso de la guía
  queda a 1 575 yd en línea recta (2 121 por el camino). En el juego, además, la carga espera a que acabe la intro.
  Tiempo y memoria de esa escena sola: 538-593 ms, 54 081-54 127 KB (pasa; tope 734 ms y 56 360 KB).

## Pruebas y escenas

- Falla antes: `python -I tools/falla_antes.py prueba_156_calidad.lua` → «sí falla con HEAD» (R7, R8, B5, N9, C2,
  R4 ×2, R10); con el arreglo, 10 pasos y 0 errores.
- Corridas: `prueba_botones.lua` (1 226 botones, 0 errores), `prueba_140_dia.lua` con `BANCO_PELEA=azar`,
  `prueba_156_recursos.lua`, `analisis156_rendimiento_posicion/quieto/entrada_tiempo.lua`.
- Suite completa (`ALFA_DIST=dist156-calidad2 python -I tools/prueba.py`, 528 s): «con problemas» solo por lo de otros
  equipos (punto 9 de «Para el coordinador»). Mis guardianes: `AVISO RECURSOS` Alfa_Nucleo textos 68 % (falla al 80 %),
  `AVISO BOTONES: 0 nuevos` (1 226 botones, 0 errores), `prueba_140_dia` con pelea al azar 508 entradas y salidas y
  0 bloqueos, `prueba_137b_bugs` 0 avisos de otras áreas, `TRAMPAS: 0 nuevas`, `SECRETOS: 0`, `NOTAS DE VERSIÓN` al
  día, `MAPA` al día, `SERIE 1.5.0: 9 escenarios, 0 fallas`.

## Para el coordinador

1. **Equipo 5 (R4):** `src/Alfa_Rutas/Motor.lua` ~817 (`N.Despues(G.DATOS_S, … AD.Cargar(true))`) carga
   `Alfa_Datos` a los 5 s y `src/Alfa_Rutas/Guias.lua:524` (`N.Despues(5, … marcarUsadas)`) corre en el mismo cuadro:
   21 ms juntos. Cambio: en Motor.lua, antes de `AD.Cargar`, si `N.HayAnimacion()` volver a intentar en 2 s (como
   `precargar` de Senderos); en Guias.lua:524, `N.Despues(7, …)` (o tras `ALFA_DATOS_LISTOS`).
2. **Equipo 2:** `N.MiPosicion()` listo (arriba). Atenuar «–»/«+» del mapa de Alfa en su tope
   (`Alfa_Mundo/Ventana.lua:919`), y revisar `Ventana.lua:921` (ic-raros) y `PanelCapas.lua:66` (Servicios en el
   minimapa): no cambian nada a la vista.
3. **Botones mudos de otros (en `tools/botones.json` con su razón):** `Kit/Piezas.lua:1798` (Comodidades >
   Pantalla > Reiniciar, no dice qué hizo; la fila es del Kit, sin dueño);
   equipo 3 `Alfa_Lya/Guia.lua:442` («¿Por dónde empiezo?»), `Alfa_Lya/Lya.lua:814` («Volver a Combate»),
   `Momentos.lua:1635` («Reactivar todos» sin nada que reactivar: que diga «Ya estaba todo activo»),
   («Tu sesión», `Inicio.lua`, ya aceptada como a propósito: solo muestra su globo); equipo 5 `Alfa_Rutas/VistaConseguir.lua:362`
   («‹ Otra cosa»), `VistaPlanes.lua:913/915` (tarjeta y «Editar» abren el plan que ya está abierto); equipo 1
   `Alfa_Enciclopedia/Pagina.lua:217` (tarjetas de lo reciente). Cuando arreglen uno: `python -I tools/botones.py
   --aceptar` lo quita (y pone «(sin revisar)» a lo nuevo: escribir la razón).
4. **`pcall` sueltos** (C2): `python -I tools/trampas.py --pcall`. Los del análisis: `Alfa_Inicio/Ficha.lua:896`
   (`Fi.Anotar`), `Alfa_Comodidades/MisionesAvisos.lua:142` (`Av.Revisar`), `Alfa_Manada/Seguir.lua:116`,
   `Alfa_Comercio/Precios.lua:751,757,770`, `Alfa_Lya/Festejos.lua:160`. Cambio: `pcall(f, ...)` →
   `N.Intentar("modulo.que", f, ...)` (devuelve igual).
5. **Equipo 3:** el reporte de Lobo Malo (`Alfa_Bienvenida/Reporte.lua:262`) ya ve los bloqueos guardados por
   `N.Bloqueos()`; puede sumar `N.FallasEnSilencio()` (o usar `N.CajaNegraTexto()`). La ventana de `/alfa
   rendimiento` (`Rendimiento.lua`) puede enseñar `N.Medidas.Texto()`.
6. **CLAUDE.md** (no lo toco): la línea «`tonumber(N.Leer(v))` da `tonumber(nil)`» ya no es trampa (C4).
7. **Al cerrar:** `python -I tools/mapa.py` (docs/MAPA.md se atrasa con cada archivo nuevo de todos) y
   `python -I tools/regresion.py --aceptar` (el pie de las páginas de contenido cambió).
8. Ninguna migración ni ajuste nuevo (`fabrica.py` sin cambios). Claves de reloj/ajustes: `claves.py` 0 nuevas.
9. **Lo que falló en la suite y no es mío** (con todo lo de la carpeta a esa hora): `prueba_133_hoy` («al entrar
   salieron avisos: ¿Te pongo al día?», G2 del equipo 5; y «al entrar a la mazmorra desde fuera no salió
   «Antes de…»», N7 del equipo 6); `prueba_137_cierre` (Cocina y el pescado de respaldo) y
   `prueba_148_e` (reparar con la hermandad sin dinero), equipo 7; `prueba_137d_datos` (reino supuesto); `fábrica:
   inicio.buffCada 3 → 10` (N8); `prueba_150_titulos_fiel` («Habla con Grosk 10880»: el PNJ del banco se llama
   «Grosk <id>» y la revisión `%d%d%d` del nombre lo toma por número de misión; el paso ahora nombra al PNJ);
   `prueba_humedales` («el plan no entrega 98208», equipo 5); `prueba_150_rendimiento_paginas` paso 5 («al abrir un mapa
   el índice de colores no siguió», `Alfa_Mundo/MisionesColor`, equipo 2); `LEGAL` «Pawn» en `Comodidades/Opciones.lua:113` y
   `Textos.lua:659` (equipo 7). `prueba_150_carga_entrada` falló en la suite (1 130 ms, 56 826 KB) por las 8 escenas
   a la vez: sola da 607 ms y 54 131 KB (pasa).
10. `docs/SIN-POLESTAR-INVENTARIO.md` se reescribió solo (`tools/sin_polestar.py`): cuenta el archivo nuevo
    `motor/Alfa/Interfaz/TextosCalidad.lua`.

## Para revisar en el juego

1. Clic en el ícono morado de Discord junto a la versión (y en «Acerca de»): sale el cuadro con el enlace ya
   seleccionado; Ctrl+C lo copia.
2. Hoy, Aventura, Mundo, Manada: el pie solo trae la versión y «Cerrar». En Ajustes > Comodidades, «Recargar»
   pregunta antes.
3. Entrar con la intro del lobo: nada se traba mientras se anima; el primer clic a Alfa (pasados 20 s) abre al
   instante.
4. `/alfa errores` tras una noche de juego: dice errores, fallas en silencio y bloqueos (aunque hayas salido del
   juego) y los copia juntos.
5. `/alfa rendimiento`: al final, «Tus últimas entradas, medidas por el juego» con la carga, el arranque, la memoria
   y el momento más pesado. Con esas cifras se mide R4/R7/R8 en el juego.
6. Caminar con la flecha y el mapa abiertos: igual de fluido (la posición sale de `UnitPosition`).

## CHANGELOG

- **Español:** «El ícono de Discord del pie de la ventana y el de «Acerca de» vuelven a funcionar: te enseñan el
  enlace listo para copiar.» · «“Recargar” ya no está en Hoy ni en las páginas de contenido, y en Ajustes te pregunta
  antes de recargar.» · «La ventana de Alfa se prepara sola un rato después de entrar: el primer clic abre al
  instante.» · «Nada se traba mientras se ve la intro del lobo: el mapa a pie se carga después.» · «Alfa pregunta
  tu posición una sola vez por cuadro: menos trabajo y menos basura mientras caminas.» · «/alfa errores guarda
  también lo que el juego le bloqueó a Alfa y lo que falló sin avisar, aunque salgas del juego.» · «/alfa
  rendimiento recuerda tus últimas entradas con lo que midió el juego.»
- **English:** «The Discord icon in the window footer and the one in “About” work again: they show the link ready to
  copy.» · «“Reload” is gone from Today and the content pages, and in Settings it asks before reloading.» · «Alfa’s
  window gets ready on its own a little after you log in: the first click opens it instantly.» · «Nothing stutters
  during the wolf intro: the walking map loads afterwards.» · «Alfa asks for your position only once per frame:
  less work and less garbage while you walk.» · «/alfa errors also keeps what the game blocked for Alfa and what
  failed silently, even after you log out.» · «/alfa performance remembers your last logins with what the game
  measured.»
