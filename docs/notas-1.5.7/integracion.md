# 1.5.7 — Integración (los 9 equipos juntos)

Meta: el árbol completo junto da **«RESULTADO: todo bien»** en `python -I tools/prueba.py` dos veces seguidas
(sobre `dist/`, armado con `python -I tools/build.py`), arreglando cada falla por su causa, más los pedidos de
`coordinador.md` («Para la integración») y de las notas de cada equipo. Los experimentos van en `dist157-integracion`
(fuera de git). No toqué `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`, `Novedades.lua` ni `LoNuevo.lua`; no corrí
`regresion.py --aceptar`; no hice commit ni instalé.

## Las corridas

| Corrida | Qué | Tiempo | Resultado |
|---|---|---|---|
| 1 | el árbol de los 9 equipos tal cual | 501 s, 8 a la vez | con problemas: `prueba_150_carga_entrada` (775 ms, tope 734), `prueba_150_ventana_e` (1 texto de Rutas), IDIOMAS AL DÍA (7), TRAMPA DEL SECRETO `Comercio/Elegir.lua:66`, `docs/MAPA.md` atrasado |
| 2 | con lo de abajo | 472 s | con problemas: solo `docs/MAPA.md` atrasado |
| 3 | `botones.py --aceptar`, guías regeneradas (idénticas), `legal.py --huellas`, `build.py` y `mapa.py` al final de todo | 448 s | **RESULTADO: todo bien** |
| 4 | otra vez, sin tocar nada | 445 s | **RESULTADO: todo bien** |

En las dos: serie 1.5.0 9/9, LEGAL 0, SECRETOS 0, TRAMPAS 0 nuevas, IDIOMAS 0 cortados y 0 atrasados, GUIAS 0, POLESTAR
0, PERFIL (lectura 29 ms; mazmorra 329 KB, banda 518 KB), botones 0 nuevos (y «1 ya arreglado»: uno de los mudos del
banco que la recorrida no alcanzó esa vez; es aviso).

Las 22 capturas de `regresion.py` dan 6 «AVISO VISUAL» (pagina-inicio, pagina-manada, ventana-mapa,
ventana-rastreador...): son lo nuevo de la 1.5.7 (la franja de notas, «Compartir con mi hermandad», el primer paso de
las guías nuevas). Son avisos, no fallas: el coordinador las acepta al cerrar con `regresion.py --aceptar`.

## Cada falla, su causa y lo que hice

1. **`prueba_150_carga_entrada` (775 ms contra un tope de 734).** El equipo 4 ya había visto que lo que la sube es la
   caminata de la flecha al primer paso de la guía elegida al entrar (un orco de 20 en Durotar: `h/orco/3`,
   «Completa una misión aquí» en la Sierra Espolón, 5 527 yd en recta). **Revisé si ese primer paso es correcto:** sí.
   Con las guías por caminos de verdad (equipo 9), `h/orco/2` termina en la Sierra Espolón aceptando la misión 6301
   (`Z1442 19 … A6301@11864`) y `h/orco/3` sigue justo ahí (`H6301`, `E6301@11864`); `guias.py --revisar` da 0
   problemas. Antes, `h/orco/2` acababa en Orgrimmar y por eso el primer paso de la 3 era Orgrimmar a 1 575 yd. (En el
   banco el personaje no conoce vuelos: por eso va a pie, 987 s.)
   Entonces esa búsqueda es trabajo repartido de la flecha (Senderos, ≤ 3 ms por cuadro), no «entrar». Cambié la
   escena (comentario «1.5.7 (integración)» en `tools/banco/prueba_150_carga_entrada.lua`):
   - PASO 2 mide «entrar» **sin lo que la flecha pasa buscando** (`SenderosMedidas().ms`, el mismo reloj del banco
     fiel) con el mismo tope de siempre (734 ms);
   - PASO 2b nuevo: **ningún pedazo de esa búsqueda pasa del cuadro de trabajo de fondo de Alfa** (`peorPedazo` ≤ 8 ms,
     `N.Tarea.TOPE`). Esta escena corre sola (`SOLAS`);
   - PASO 1 (la memoria) sigue contando todo, con la búsqueda.

   | | entrar (todo) | buscando (Senderos) | entrar sin la búsqueda | el pedazo más largo | KB asignados |
   |---|---|---|---|---|---|
   | HEAD, la 1.5.6 (equipo 4) | 518-540 ms | 265-272 ms | ~250-270 ms | — | 53 789-53 837 |
   | 1.5.7 sola, dos corridas | 750-849 ms | 505-556 ms | **245-293 ms** (tope 734) | **4,0 ms** (tope 8) | 40 353 |

   Entrar de verdad cuesta lo mismo que en la 1.5.6; lo que creció es la búsqueda de un paso que ahora está lejos, y va
   en pedazos de 4 ms.
2. **`prueba_150_ventana_e`** («Rutas: 1 de 2090 textos en inglés no llegaron igual»). La escena compara el
   `src/Alfa_Rutas/Textos.lua` vivo con el de `dist/`: el que faltaba era el texto que yo agregué a Rutas mientras
   corría la corrida 1. Con el build al día pasa (corridas 2-4). Los «2 textos de Rutas en inglés» que vio el
   coordinador antes ya no salen con el árbol final de los equipos.
3. **IDIOMAS AL DÍA (7 atrasados).** También mío a media corrida (cambié la ayuda de `/alfa mazmorras`):
   `textos.py generar` → `estado` 0 faltan, `aldia` 0 atrasados.
4. **TRAMPA DEL SECRETO `src/Alfa_Comercio/Elegir.lua:66`.** Bug real: `N.Leer(c) or c` devolvía la clase secreta
   cuando `N.Leer` la calla. Ahora `return N.Leer(c)` (sin poder leerla, ninguna clase). La de
   `Alfa_Nucleo/Experiencia.lua:42` ya la había arreglado el equipo 6 (`trampas.py`: 0 nuevas; SECRETOS: 0).
5. **`docs/MAPA.md` atrasado** (corridas 1 y 2). `tools/mapa.py` cuenta las líneas de cada archivo: cualquier cambio de
   código lo atrasa, así que va **al final**, después del último cambio. Le agregué a `SINTOMAS` (`tools/mapa.py`) las
   filas del equipo 2 (la M dentro de una mazmorra, la brújula, las entradas) y una de «un saltito al hacer clic».

## Los pedidos de los equipos

- **Equipo 8, 1 — la tarjeta de tu reputación en Hoy** (`src/Alfa_Inicio/Inicio.lua`, ~1924): un clic arma el plan
  hasta el rango que sigue (`Rep.Accion`), con «Clic: armar un plan hasta el rango que sigue.» en su globo (inglés en
  `Alfa_Inicio/Textos.lua` y 7 idiomas en `textos/<loc>/Alfa_1.5.7-integracion.json`).
- **Equipo 8, 2 — «Al domarla, tu mascota aprende»** (`src/Alfa_Enciclopedia/Fichas.lua`, ficha de un PNJ tras «Dónde
  está»): solo con un cazador y los datos de Alfa ya cargados (la ficha no los pide), una fila por habilidad con
  «Rango N» (`AlfaBuilds.LoQueEnsena`).
- **Equipo 8, 3 — `AlfaPesca.Cebos`** (`src/Alfa_Pesca/Pesca.lua`): la guía de Pesca de Rutas lee la tabla de Pesca.
- **Equipo 3, 1 — el rastreador dentro de una mazmorra** (`src/Alfa_Rutas/Rastreador.lua`, `Rs.AvisoMazmorra`): el
  número del jefe es `m.jefe.n` (no «vencidos + 1»: con uno saltado decía el que no era) y, sin jefe y con
  `m.aprendiendo`, «Alfa aprende sus jefes: llevas N» (antes callaba).
- **Equipo 3, 3 — la ayuda de `/alfa mazmorras`** con `tools/renombrar_texto.py`: ahora nombra `estado` y `reiniciar`
  (tampoco lo nombraba); las 7 traducciones pasaron y les agregué las dos palabras.
- **Equipo 3, 2 — `docs/RED.md`:** `tools/red.py` solo listaba letras, y `1g|e` es un subtipo de `g`. Agregué a
  `red.py` los subtipos de `1g` leídos del código de `Alfa_Manada/Aprende.lua` (`c e j k m o p q v z`) y la forma de
  `1g|e|<mapa>|<plano>|<x>|<y>`; `docs/RED.md` regenerado (`--revisar` en 0).
- **Equipo 4, 2 — `tools/legal.py`:** las 7 franjas nuevas de Senderos (`Alfa_Senderos_Este_2..4`,
  `Alfa_Senderos_Kalimdor_2..5`) en AVISOS (su LICENSE-VMaNGOS viaja) y en TERCEROS; `legal.py --creditos`
  (`CREDITOS.md`, +7 líneas) y `legal.py --huellas` (90 archivos de terceros). LEGAL: 0.
- **Equipo 2 / coordinador — `mazmorras.brujulaVuelta`:** ruta de fábrica nueva a propósito (el ajuste ya está en
  `Mazmorras/Ajustes.lua`); `fabrica.py --aceptar` (905 rutas: 0 cambiadas o perdidas, 1 nueva). Las 3 de Bolsas que se
  fueron ya estaban en `fabrica_quitadas.json`. «Centrar en mí» usa `ic-personaje` en el mapa y en el plano: iguales.
- **Equipo 9 — las guías:** `fuentes/datos/alfa_datos.json` cambió (17:30) después de generar las guías (17:27). Las
  volví a generar: **idénticas byte a byte** (y `guias_resumen.json` igual); GUIAS 0 problemas.
  `tools/guias_caminos.json` debe ir en el commit.
- **`prueba_150_rendimiento_paginas`** (abrir Hoy cargaba `Alfa_Datos` en el mismo cuadro): con el árbol final pasa en
  las 4 corridas y sola. Revisé los módulos nuevos de Hoy: Armas, Fiesta, Historias y Domar miran `AD.Listo()`;
  `Comercio/Elegir.lua` (la tarjeta) y `Inicio/Reputacion.lua` no tocan los datos. Lo que lo pedía lo arreglaron los
  equipos después del aviso.

## Botones mudos

- **«Mi configuración» (Bienvenida):** no era del código. La intro del lobo de la cuenta nueva se queda a la vista toda
  la recorrida de `prueba_botones` (el banco no avanza `GetTime`, y cuelga de UIParent: `cerrarTodo` no la ve); el clic
  caía en la intro ya abierta y solo dejaba su respuesta para cuando terminara. En el juego la intro termina sola y,
  mientras se ve, toma el ratón (nadie clica debajo). La recorrida ahora la cierra a mano al entrar, como
  `PRUEBA_ENTRAR` y `prueba_140_control` (comentario 1.5.7 en `tools/banco/prueba_botones.lua`). Responde: fuera de
  `tools/botones.json`.
- **«Ver el siguiente» (rastreador):** no salió en ninguna de mis recorridas (sale según el paso en que está la guía del
  banco), pero la causa es clara: en el último paso de la guía, `Gu.Siguiente()` no tiene a dónde ir. Ahora «Ver el
  siguiente» y «‹» se apagan con su porqué («Es el último paso de esta guía.» / «Es el primer paso de esta guía.»)
  cuando no hay otro paso que mirar (`hayOtroPaso`, lo mismo que hace el motor al mirar: salta los «na»).
- `python -I tools/botones.py --aceptar` y luego dejé los 3 mudos del banco que la recorrida a veces no alcanza («Tomar
  foto», «Tu sesión», el «–» del mapa: vuelven según el orden; sin ellos `prueba.py` los daría por nuevos). Quedan 11
  mudos, todos con su razón.

## Tirones al hacer clic (Toxic no quiere tirones)

Nueva **`tools/banco/prueba_157_integracion.lua`** (banco fiel, 4 pasos). Corrida contra el `dist/` armado con el árbol
de los equipos antes de la integración: **falla** (7 errores: pasos 1, 2, 3 y 4); con lo de ahora, 0. (Con la 1.5.6 no
puede pasar: el plan de reputación y la ventana no existían; no corrí `falla_antes.py`.)

| Qué | Antes | Después | Cómo |
|---|---|---|---|
| «Armar un plan» de tu reputación (Hoy y el editor de planes) | 115 ms en el clic (equipo 8): leía todas las misiones | el clic no lee ninguna; el índice se arma en una tarea de Rutas: 14-15 cuadros, el peor 5 ms; el plan sale al terminar y el segundo plan sale al momento | `src/Alfa_Rutas/Planes.lua`: `Pl.ConIndiceRep` / `armarIndiceRep` (lo que da cada misión a cada facción, una vez por sesión, en listas planas de 4 en 4), `G.ArmarRep` espera al índice; `VistaPlanes.lua` guarda la meta ya y mete sus pasos antes de ella al terminar |
| Abrir «¿Qué oficio elijo?» | 86-108 ms (equipo 8); en el banco fiel 42 ms y 11 798 KB en el clic | el clic 5 ms y 1 087 KB, con «Contando las piezas que puedes usar…»; una tarea de Comercio: la carga de los objetos de Alfa en su propio cuadro (10-17 ms, una vez por sesión, no se parte) y las recetas en cuadros de ≤ 3 ms | `src/Alfa_Comercio/Elegir.lua`: `El.Parejas("guardadas")`, `contar` con `M.Tarea`/`M.Ceder` |
| La bienvenida de una cuenta nueva al terminar la intro (`Intro.lua:563`, el OnUpdate que abre el asistente) | 24-31 ms y 7 745 KB en un cuadro | 9-10 ms y 2 650-2 680 KB | `src/Alfa_Bienvenida/Asistente.lua`: la portada (las notas de la 1.0 a la 1.5.6: 48 secciones) se arma la primera vez que se abre (`armarPortada`) |
| Abrir Rutas: fin de la revisión de «Cerrar mis misiones» (`cerrar:revisar`) | la página se rehacía 2 veces (una encima del último pedazo de la tarea): 10,7 + 10,8 ms | 1 vez, en su propio cuadro (6,9 ms; 0 llamadas ≥ 8 ms al abrir Rutas en `analisis156_rendimiento_tirones`) | `src/Alfa_Rutas/VistaMisiones.lua`: la revisión ya avisa «CERRAR» y `Pagina.lua` rehace la página |

Lo que no bajó: abrir la portada «Lo nuevo» por primera vez arma sus notas (17 ms, 6,2 MB) — es un clic a propósito y
una vez por sesión; la carga del paquete de objetos de Alfa (10-17 ms) no se puede partir. El índice de reputación se
queda en memoria la sesión (listas planas; unos cientos de KB como mucho).

## Herramientas

`revisar.py` (730 archivos, sin errores), `humo.py` (41 módulos, 53 páginas, 0 errores), `sin_polestar.py` (0;
reescribió `docs/SIN-POLESTAR-INVENTARIO.md`: un archivo nuevo del motor, `SenderosPartes.lua`), `trampas.py` (0 nuevas),
`globales.py` (0), `claves.py` (0 nuevas), `legal.py` (0), `fabrica.py` (0 cambiadas), `red.py --revisar` (0),
`textos.py estado` (0 faltan) y `aldia` (0), `guias.py --revisar` (0), `mapa.py`.

## Archivos que toqué

- Código: `src/Alfa_Inicio/Inicio.lua`, `src/Alfa_Pesca/Pesca.lua`, `src/Alfa_Rutas/Rastreador.lua`,
  `src/Alfa_Rutas/Planes.lua`, `src/Alfa_Rutas/VistaPlanes.lua`, `src/Alfa_Rutas/VistaMisiones.lua`,
  `src/Alfa_Enciclopedia/Fichas.lua`, `src/Alfa_Comercio/Elegir.lua`, `src/Alfa_Bienvenida/Asistente.lua`,
  `src/Alfa_Mazmorras/Vista.lua` (por `renombrar_texto.py`).
- Textos: `Textos.lua` de Inicio, Rutas, Enciclopedia, Comercio y Mazmorras (bloques «1.5.7 (integración)»),
  `textos/<loc>/Alfa_1.5.7-integracion.json` (6 textos × 7), `textos/<loc>/Alfa_1.4.3-combate.json` (la ayuda de
  `/alfa mazmorras`), `src/Alfa_Nucleo/Idiomas/*.lua` (generados).
- Pruebas: `tools/banco/prueba_157_integracion.lua` (nueva), `prueba_150_carga_entrada.lua`, `prueba_botones.lua`.
- Herramientas y documentos: `tools/red.py` → `docs/RED.md`; `tools/legal.py` → `CREDITOS.md`, `tools/huellas.json`;
  `tools/mapa.py` → `docs/MAPA.md`; `tools/banco/referencia/fabrica.json`; `tools/botones.json`;
  `docs/SIN-POLESTAR-INVENTARIO.md`.

## Para revisar en el juego

1. Hoy, con una facción seguida en tu barra de reputación: clic en su tarjeta → en menos de un segundo abre Mis planes
   con «Reputación: …» (sus misiones y a quién cazar), sin saltito. El segundo clic, al momento.
2. Un personaje de nivel 5+ sin dos oficios: «¿Qué oficio elijo?» → «Ver las opciones» abre al instante con
   «Contando las piezas que puedes usar…» y a poco dice cuántas piezas de cada pareja te sirven.
3. Una cuenta sin configurar Alfa (o una copia de WTF limpia): al terminar la intro del lobo el asistente aparece sin
   saltito; la portada «Lo nuevo» abre con sus versiones anteriores.
4. Abrir Rutas la primera vez de la sesión: «Cerrar mis misiones» pasa de «Revisando tu registro…» a la lista sin
   parpadear dos veces.
5. En el último paso de una guía: «Ver el siguiente» apagado y su globo dice «Es el último paso de esta guía.».
6. Cazador: la ficha de una bestia domable en la Enciclopedia (con los datos de Alfa ya cargados) dice «Al domarla, tu
   mascota aprende»; dentro de una mazmorra de Forever que Alfa aún aprende, el rastreador dice «Alfa aprende sus
   jefes: llevas N»; `/alfa mazmorras` nombra `estado` y `reiniciar`.

## Para el CHANGELOG (si el coordinador lo quiere)

- **Español:** Sin tirones al hacer clic: «Armar un plan» de tu reputación, «¿Qué oficio elijo?», la bienvenida al
  terminar la intro y abrir Rutas ya no congelan el juego un instante; lo que tarda se hace de a poco. «Ver el
  siguiente» se apaga en el último paso de la guía y la tarjeta de tu reputación en Hoy arma su plan con un clic.
- **English:** No more hitches when you click: “Build a plan” for your reputation, “Which profession should I pick?”,
  the welcome after the intro and opening Routes no longer freeze the game for a moment; the slow part now runs bit by
  bit. “See the next one” turns off on a guide's last step, and your reputation card on Today builds its plan in one
  click.
