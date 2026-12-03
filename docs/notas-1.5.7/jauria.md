# 1.5.7 — Equipo 7 (jauria): La Jauría y lo propio de Forever

Dueño de `src/Alfa_Manada/*` (menos Aprende.lua, Clan.lua y la línea de Botin.lua), `src/Alfa_Bienvenida/Asistente.lua`,
los nuevos `src/Alfa_Rutas/Historias.lua`, `Legado.lua` y `Fiesta.lua`, `src/Alfa_Enciclopedia/Legado.lua`,
`src/Alfa_Inicio/ParaTi.lua` y `src/Alfa_Lya/Festejos.lua`, `Ahora.lua`. Sale de `analisis-contenido.md` (P4, C10, C7,
C6, C8). Build en `dist157-jauria`.

## Acuerdos (lo que publico para otros)

- **La Jauría:** `AlfaManada.CompartirHermandad(si, opts)`, `AlfaManada.CompartesHermandad() -> "todo"|"parte"|"nada"`,
  `AlfaManada.PreguntaHermandad() -> { titulo, texto, opciones, leer, guardar }` (`src/Alfa_Manada/Hermandad.lua`).
  `opts.aviso = false`: sin la tarjeta de «Deshacer» (el asistente la usa así).
- **Rutas:** `AlfaRuta.Historias(sinCargar)`, `HistoriaTarjeta()`, `HistoriaIr(id)`, `AbrirHistorias()`;
  `AlfaRuta.LegadoEnCamino()`, `LegadoTarjeta()`, `LegadoPartes(id)`, `LegadoGuiar()`;
  `AlfaRuta.FiestaHoy()`, `FiestaTarjeta()`, `AbrirFiesta()`, `FiestaResumen(sinCargar) -> nombre, misiones, comerciantes`.
  Con `sinCargar = true` no cargan el paquete `Alfa_Datos` si aún no está (Lya los mira así).
- **Lya:** `AlfaLya.FestejarHistoria(linea, nombre)` y `AlfaLya.FestejarMetaManada(meta, tuyas, lobos)` (`Festejos.lua`).
- **Para ti ahora** (`ParaTi.lua`): `Pt.FOREVER = { "FiestaTarjeta", "HistoriaTarjeta", "LegadoTarjeta" }` lee las tarjetas
  de `AlfaRuta`; cada una trae `descartarClave` y ParaTi le pone su «Ahora no». El equipo 8 agregó «¿Qué oficio elijo?»
  debajo (su toque fino), sin choque.
- **Datos (equipo 1):** uso `AD.DeFiesta(fiesta)` / `AD.MisionesDeFiesta(fiesta)` del Contrato (y `AD.Mision`, `AD.Lado`,
  `AD.Info`, `AD.Lugares`, `AD.Mundo`, `AD.EntradaMazmorra`, `AD.Nombre`, `AD.LineasHistoria`, `AD.LineaDeMision`,
  `AD.ZonasMision`, `AD.EnMapa`, `AD.Listo`). Sin `AD.DeFiesta`, el respaldo es `MisionesDeFiesta`; sin las dos, ninguna
  tarjeta (sin error).
- **Red:** ninguna letra nueva. El censo (`1k|v`) lleva un 5.º campo opcional (abajo). `tools/red.py`: 38 tipos, 0 letras
  repetidas; `docs/RED.md` sin cambios.
- **Migración 14:** no hizo falta. Ningún valor de fábrica cambia: los cuatro ajustes siguen apagados de fábrica y la
  pregunta se recuerda como dato (`N.Datos("manada").hermandadPreguntado`). `tools/fabrica.py`: 907 rutas, 0 cambiadas.

## Lo que hice

### P4 — La Jauría con una sola pregunta (`Alfa_Manada/Hermandad.lua` nuevo, `Censo.lua`, `Pagina.lua`, `LoQueCompartes.lua`, `Manada.lua`, `Bienvenida/Asistente.lua`)
- **La pregunta:** «¿Compartes con tu hermandad tu clase, nivel, semana y logros?» con «Solo mi versión de Alfa» o «Sí,
  con mi hermandad». Un clic prende (o apaga) `botinCompartir`, `semanaCompartir`, `logrosCompartir` y `quienTiene` con
  `N.ConDeshacer` (aviso con «Deshacer») y `ALFA_CAMBIO_MASIVO` (cuenta como una sola decisión en «Lo más usado»).
  **Nunca** `manada.compartir` (la ubicación), ni notas, lugares, ignorados o lo que Alfa aprende. `Clan.lua` sin tocar.
- **Dónde sale (ninguna ventana sola):** en el paso de La Jauría del asistente, debajo de la del mapa (y en su resumen);
  para quien ya configuró, como tarjeta arriba en la página de La Jauría hasta que conteste (solo en una hermandad y si
  no comparte ya los cuatro); en los ajustes, «Compartir con mi hermandad» con «Cambiar» (el diálogo) y el estado;
  y `/alfa manada hermandad sí|no`. Los cuatro interruptores siguen sueltos para afinar.
- **El censo dice qué comparte cada lobo:** `1k|v|<versión>|<nivel>|<mapa>|<marcas>` (b botín, s semana, l logros,
  t «¿Quién tiene…?»). Sin nada que compartir el mensaje es el de siempre (4 campos). Al llegar: con 5.º campo, sus letras
  (solo minúsculas, hasta 8; se quedan las conocidas); sin él, un Alfa 1.5.7 o más nuevo = no comparte nada (`""`) y uno
  de antes = no se sabe (`nil`, no cuenta). Un Alfa de antes lee solo los campos 2 a 4: compatible en los dos sentidos.
  El mapa sigue en 0 sin `manada.compartir`. Al cambiar lo que compartes (con la pregunta o a mano), el censo sale una vez.
- **Cada sección dice cuántos comparten o se pliega:** «La semana de la manada», «Botín para la manada» y «¿Quién
  tiene…?» empiezan con «2 de 5 lobos con Alfa 1.5.7 comparten su semana» (de lo que dice el censo). Si nadie lo comparte
  y tú tampoco: la semana queda en tu fila con «Compartir con mi hermandad»; «¿Quién tiene…?» en una línea con su botón
  (sin el campo de búsqueda); el botín, igual. «Lo que compartes» junta los cuatro en una sola frase cuando van juntos.
- **Regla 3:** nada nuevo sale; todo sigue siendo mensaje de addon oculto a la hermandad (o susurro oculto de respuesta),
  con el freno de la Red y nunca dentro de instancias. La prueba cuenta 0 llamadas a `SendChatMessage`.

### C10 — La meta de la manada (`Alfa_Manada/Logros.lua`, `Pagina.lua`, `Lya/Festejos.lua`)
- `Lo.MetaManada()`: «Esta semana, entre todos: 110 misiones (50)» con su barra (`K.Progreso`) en «La semana de la
  manada», y debajo «La semana pasada fueron 100: la meta es un poquito más. Tú llevas 10.».
- La meta sale sola de las misiones de la semana pasada +10 % (a la decena), o 25 por lobo sin semana pasada; una vez
  puesta no baja en la semana. Hace falta que tú y otro lobo compartan su semana; si no, la sección dice cuántos faltan.
- Solo con lo que ya viaja (`1S`): la cuenta de la semana se recuerda por cuenta (`semanaCuenta`, `semanaPasada`,
  `metaManada`). Al cumplirla, Lya lo festeja una vez por semana (`AlfaLya.FestejarMetaManada`, con cuánto aportaste);
  sin Lya, un aviso. Se revisa con cada `1S` que llega y en el reloj de cada minuto que ya existía.

### C7 — Las historias de Forever (`Alfa_Rutas/Historias.lua` nuevo, `Inicio/ParaTi.lua`, `Lya/Festejos.lua`, `Lya/Ahora.lua`)
- Las 3 líneas y 22 misiones de `Alfa_Datos/Historia.lua`, que nadie enseñaba. En «Para ti ahora»: la historia que llevas
  (su nombre del juego, `C_QuestLine.GetQuestLineInfo`), «5 de 11» y la siguiente con «Llévame» (si la llevas, a su
  objetivo; si no, donde empieza: `AD.ZonasMision` + `AD.EnMapa`); «Ver las historias» abre `/alfa historias`.
- Sin ninguna empezada, solo se ofrece una que el juego te ofrece en su mapa (`C_QuestLine.GetAvailableQuestLines`) y a
  tu nivel (niveles de zona de Alfa). Una línea que el juego no nombra y de la que no llevas nada no sale.
- Al entregar la última de una línea, Lya lo festeja (una página de tu historia, una vez por personaje). Solo una misión
  con número ≥ 90000 mira las historias (las demás no cargan nada); en combate espera al final de la pelea.
- Lya, de vez en cuando (como lo demás «del momento», 6 h): «¿Seguimos con «X»? Le faltan N misiones.» — solo si los
  datos ya estaban cargados.

### C6 — Los retos del Legado en tu camino (`Alfa_Rutas/Legado.lua` nuevo, `Enciclopedia/Legado.lua`, `Inicio/ParaTi.lua`)
- Del juego y solo lectura (pcall): retos con `GetCategoryList/GetCategoryNumAchievements/GetAchievementInfo` y partes con
  `GetAchievementCriteriaInfo(id, i)` (tipo e id). Lugar de cada parte: tipo 0 (criatura) sus lugares de Alfa o, si es un
  jefe dentro de una mazmorra, la entrada de esa mazmorra (`AD.EntradaMazmorra`, con su nombre del juego); tipo 27
  (misión) la llevas o quien la da; lo demás, solo la cuenta.
- En «Para ti ahora»: «Reto del Legado · Mazmorras de 15 a 25 · llevas 1 de 3 · el más cercano: Mutanus (Los Baldíos)»
  con «Guíame». Sin nada a la mano, solo un reto que ya va por la mitad.
- Lya: al avanzar ese reto (el que viste en Hoy), una línea: «¡Uno menos para «X»! Llevas 2 de 3…». `CRITERIA_UPDATE` solo
  mira lo ya armado (no recorre los retos con cada criatura).
- La ficha «Puntos del legado» de la Enciclopedia pone arriba «En tu camino» con la flecha; nuevo `Lg.Partes(id)`.
- Punto en `/alfa confirmar` (`rutas.legadoCamino`): qué tipos usa Forever en sus retos solo se ve en el juego.

### C8 — La fiesta de hoy (`Alfa_Rutas/Fiesta.lua` nuevo, `Inicio/ParaTi.lua`, `Lya/Ahora.lua`)
- Qué fiesta hay: el calendario del juego (eventos HOLIDAY de hoy, su `eventID`); si no responde, las de fecha fija
  (141, 324, 341). Sus misiones a tu nivel (sin hacer, de tu bando) y sus comerciantes a ≤ 15 min, de `AD.DeFiesta`.
- En «Para ti ahora»: «Halloween de Azeroth · 4 misiones de la fiesta a tu nivel · 2 comerciantes de la fiesta cerca» con
  «Guíame» (a quien da la primera) y «Ver todo» (cada una con «Guíame»). Sin fiesta no sale nada.
- Lya, en su línea de fiesta de cada día (ya existía): «…Te dejé en Hoy 4 misiones de la fiesta a tu nivel.».
- Punto en `/alfa confirmar` (`rutas.fiestaHoy`).

### Lya y «Pregúntale a Lya»
- Cinco respuestas nuevas: qué comparto con mi hermandad, la meta de la manada, las historias, el reto del Legado y la
  fiesta. Nada de avisos nuevos fuera de los festejos de arriba (una vez cada uno).

## Antes y después (medido)
- **P4:** antes 4 interruptores en 2 secciones, cada uno apagado de fábrica, 0 secciones decían quién comparte; el censo
  no sabía qué compartía cada lobo. Después: 1 pregunta (1 clic, con «Deshacer»), y la semana, el botín y «¿Quién
  tiene…?» dicen «N de M lobos con Alfa 1.5.7» o se pliegan. Mensaje del censo: igual de largo sin compartir; con todo,
  5 letras más («|bslt»).
- **C7/C6/C8/C10:** antes 0 lugares del lado del jugador leían `Historia.lua`, el Legado no se cruzaba con tu camino y
  la fiesta solo sacaba PNJ de las guías. Después: 3 historias con avance, el reto más a la mano, la fiesta con sus
  misiones y la meta de la semana.
- **Costo** (escena `prueba_157_jauria.lua`, paso «medida», banco en esta PC; líneas `MEDIDA`): cada tarjeta se arma
  como mucho una vez cada 30-60 s (Hoy repinta cada segundo y lee su caché): historia 0,24 ms armada / 0,02 ms de su
  caché; legado 0,02 / 0,02 ms; fiesta 0,02 / 0 ms (con los datos de banco). Contar quién comparte con **300 lobos** en
  el censo: primero 2,6 ms (armaba la lista ordenada del censo), ahora **0,35 ms**, una vez por cambio del censo (la
  página lo mira en su firma cada 2 s y sale de la caché).
- **Nada pesado de fondo:** `CRITERIA_UPDATE` (llega con cada criatura) solo mira el reto que ya armaste en Hoy; una
  misión entregada solo mira las historias si su número es ≥ 90000; Lya nunca carga `Alfa_Datos` para platicar.

## Pruebas
- **Nueva:** `tools/banco/prueba_157_jauria.lua` (12 pasos). `python -I tools/falla_antes.py prueba_157_jauria.lua`:
  **sí falla con HEAD** (P4, C10, C7, C6 y C8: nada de esto existía). Con lo mío: 0 errores.
- **Viejas que corrí (`dist157-jauria`), todas en 0:** `prueba_127_lya`, `127_manada`, `128_manada`, `129_inicio`,
  `129_lya`, `129_manada`, `130_lya`, `130_manada`, `131_manada`, `132_hoy`, `132_manada`, `133_hoy`, `133_manada`,
  `137_hoy`, `137b/138_enciclopedia`, `140_social`, `142_social`, `143_lya`, `143_manada`, `143_uxb`, `148_bienvenida`,
  `149_c`, `150_datos_enciclopedia`, `150_enciclopedia_abrir`, `150_social`, `156_combate` (el censo por susurro),
  `131_nucleo`, `139_revision`, `140_bugs`, `144_ruco`; `prueba_botones` con `BANCO_PAGINAS=manada,inicio` (264 botones,
  0 con error, ningún mudo nuevo) y `prueba_letras` (0 descentrados).
- Herramientas: `tools/red.py` (0 letras repetidas), `claves.py` (0 nuevas; la clave de reloj `manada.censo.envio` se
  comparte a propósito con `Censo.lua`: `-- claves: ok`), `fabrica.py` (0 cambios), `sin_polestar.py` (0), `globales.py`
  (0), `revisar.py` (sin errores), `latidos.py` (0), `trampas.py` (0 nuevas), `textos.py estado/generar/aldia` (lo mío al
  100 % en los 7 idiomas: `textos/<loc>/Alfa_1.5.7-jauria.json`).
- Pruebas viejas cambiadas: **ninguna**. Dos cosas que las viejas atraparon y arreglé en el código: el 5.º campo vacío
  rompía `prueba_139_modulos` (sin nada que compartir, el censo ya no cambia) y la semana plegada escondía tu fila
  (`prueba_129_manada`: ahora tu fila queda, con el botón en ella); el botón del botín volvió a «Compartir mi clase y
  nivel» con su línea en el chat (`prueba_132_manada`).
- `prueba_150_rendimiento_paginas` me atrapó algo: la tarjeta de las historias cargaba `Alfa_Datos` en el mismo cuadro de
  abrir Hoy. Ahora las tres tarjetas usan `M.DatosParaHoy()` (Historias.lua): los datos se piden un segundo después y Hoy
  se rehace con `ALFA_DATOS_LISTOS` (Hoy en frío: 19 ms, 5,3 MB; la prueba en 0).
- `python -I tools/prueba.py` con `dist157-jauria`: lo mío en verde (IDIOMAS 0 textos cortados en 10 lenguas, RED 0,
  CLAVES 0 nuevas, GLOBALES 0, LATIDOS 0, POLESTAR 0, PARECIDO 0, LEGAL 0, MEMORIA 0, ESCENARIO 7 «solo, sin hermandad
  ni grupo» bien). Lo que falló no es mío (abajo). Final: las 22 escenas de arriba otra vez, todas en 0.

## Lo que no se pudo y por qué
- **Fiesta:** al final del día el equipo 1 ya entregó `AD.DeFiesta`. Con el paquete de verdad (escena temporal, ya borrada):
  Halloween 15 misiones / 7 PNJ, Festival de Invierno 27 / 22, Solsticio 13 / 12; con un nivel 42, «12 misiones de la
  fiesta a tu nivel» y `FiestaHoy()` en 1 ms. En el banco las misiones salen sin lugar (no hay mapas medidos), así que
  «Guíame» solo se probó con datos de banco: confírmenlo en el juego un día de fiesta.
- **Historias de la otra facción:** el paquete no dice de qué facción es cada línea; para una sin empezar me fío de
  `GetAvailableQuestLines` del juego (confirmar en el juego).
- **Retos del Legado:** qué tipo de parte usa Forever (criatura, encuentro, misión…) no se ve en el banco; si usa otro
  tipo (p. ej. «vencer un encuentro»), la tarjeta sale solo con la cuenta y sin «Guíame».
- No se tocó `Clan.lua` ni la ubicación, como pide el BRIEF.

## Para el coordinador
- `src/Alfa_Bienvenida/Novedades.lua` / `src/Alfa_Lya/LoNuevo.lua` (tuyos): puntos de la versión para lo de este equipo
  (abajo, las líneas del CHANGELOG sirven tal cual).
- Fallas que vi en `prueba.py` y **no son mías** (otros equipos a medio trabajo, archivos de ellos):
  - `Alfa_Nucleo/Experiencia.lua:185` (equipo 6): «attempt to perform arithmetic on a secret value» en `prueba_140_dia`
    (los 7 días), en el ESCENARIO 5 (secretos en una mazmorra) y TRAMPA DEL SECRETO (`Experiencia.lua:42`,
    `Comercio/Elegir.lua:66`);
  - `prueba_128_lya` «Fin de mazmorra» (`Lya/FinMazmorra.lua`, equipo 3), «una vuelta más rápida no fue récord»,
    el podio y «al salir no dijo lo que aprendió» (equipo 3);
  - `prueba_ajustes` fábrica de `bolsas.avisoCasiLleno`, `bolsas.ponteEsto`, `qol.bagsLow` (equipo 6, migración 12);
  - NOTAS (Novedades.lua / LoNuevo.lua) y MAPA atrasado: tuyos;
  - `prueba_150_carga_entrada` (1111-1282 ms contra un tope de 734): es la máquina cargada con 9 equipos; con HEAD
    (`falla_antes.py --ver`) da lo mismo, 1270 ms;
  - `prueba_botones` «Bienvenida > Mi configuración» sin efecto: también sale con HEAD (lo de `tools/botones.json`, equipo 8).
- Toqué con Edit (toque fino, bloque `-- 1.5.7 (jauria)`): `Textos.lua` de Manada, Rutas, Lya, Bienvenida y Enciclopedia;
  `.toc` de Manada (`Hermandad.lua`) y Rutas (`Historias.lua`, `Legado.lua`, `Fiesta.lua`, al final).
- `docs/MAPA.md`: archivos nuevos `Alfa_Manada/Hermandad.lua`, `Alfa_Rutas/Historias.lua`, `Legado.lua`, `Fiesta.lua`.

## Para revisar en el juego
1. Con un personaje en una hermandad que ya configuró Alfa: abre La Jauría. Arriba sale «¿Compartes con tu hermandad tu
   clase, nivel, semana y logros?»; «Sí, con mi hermandad» prende los cuatro (aviso con «Deshacer») y la tarjeta se va.
   `/alfa manada estado` sigue diciendo que el mapa no te ve.
2. Con dos lobos 1.5.7 en la hermandad (uno comparte, otro no): «La semana de la manada» dice «1 de 2 lobos con Alfa 1.5.7
   comparten su semana»; con los dos compartiendo y misiones en la semana, sale la meta con su barra.
3. `/alfa historias`: las historias de Forever con su nombre del juego, su avance y «Llévame» a donde empieza la siguiente.
4. Hoy con un personaje de nivel 15-25: «Reto del Legado» con lo que te falta y «Guíame». Si no sale, `/dump
   GetAchievementCriteriaInfo(<id de un reto>, 1)` y anotar el tipo (2.º valor).
5. Un día de fiesta del calendario: «La fiesta de hoy» en Hoy con sus misiones a tu nivel y «Guíame».
6. El asistente (Ajustes > Bienvenida > Configurar): en «¡A cazar!», la pregunta de la hermandad debajo de la del mapa.

## CHANGELOG
**Español**
- La Jauría con una sola pregunta: «¿Compartes con tu hermandad tu clase, nivel, semana y logros?». Un clic, con
  «Deshacer», y nunca dónde estás. Cada sección dice cuántos lobos comparten o se pliega a una línea.
- La meta de la manada: «Esta semana, entre todos: 300 misiones», con su barra, armada con lo de la semana pasada. Lya
  aúlla cuando se cumple.
- Las historias de Forever: en Hoy, la historia que llevas, cuántas misiones te faltan y «Llévame» a la siguiente
  (todas en /alfa historias). Lya festeja cuando terminas una.
- Los retos del Legado en tu camino: en Hoy, el reto que tienes más a la mano, lo que te falta y «Guíame».
- La fiesta de hoy: cuando el calendario dice que hay fiesta, sus misiones a tu nivel y sus comerciantes cerca, en Hoy.

**English**
- La Jauría with a single question: “Share your class, level, week and achievements with your guild?”. One click, with
  “Undo”, and never where you are. Each section says how many wolves share, or folds into one line.
- The pack goal: “This week, all together: 300 quests”, with its bar, built from last week. Lya howls when you reach it.
- Forever stories: in Today, the story you're on, how many quests are left and “Take me” to the next one (all of them in
  /alfa historias). Lya celebrates when you finish one.
- Legacy challenges on your way: in Today, the challenge closest at hand, what you're missing and “Guide me”.
- Today's festival: when the calendar says there's a festival, its quests at your level and its vendors nearby, in Today.
