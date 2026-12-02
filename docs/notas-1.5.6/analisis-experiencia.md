# 1.5.6 — Análisis: experiencia del jugador y primera impresión

Área: lo que ve y siente quien **actualiza y entra** (intro, «Lo nuevo», Hoy, avisos, Lya, anuncios),
la ventana de Alfa y el HUD. Solo análisis: no se tocó `src/`, `motor/` ni `tools/` (salvo tres escenas
de medición nuevas, abajo). Build propio: `dist156-experiencia` (versión 1.5.5 de HEAD).

## 1. Resumen

1. **Actualizar Alfa no se nota.** Desde la 1.4.1 (15 versiones) no hay notas de versión
   (`M.NOTAS` termina en la 1.4.0). Al entrar con una versión nueva salen la intro y el saludo de Lya,
   y nada dice que algo cambió. «Lo nuevo para ti» existe, pero está en Hoy a 700 px, debajo de lo que se
   ve sin bajar (489 px). Y «Lo nuevo en Alfa 1.5.5 › Ver» abre las notas **de la 1.4.0**.
2. **El anuncio grande tapa la flecha.** Los dos usan el mismo lugar de fábrica: el anuncio cubre el
   100 % del cuadro de la flecha, y la distancia y el paso se transparentan, revueltos con el nombre de
   la zona (captura). Pasa con cada anuncio de zona, nivel o ciudad.
3. **Ruido medido: 37 cosas encima en la primera hora** con los ajustes de fábrica (y el reloj como en el
   juego). Casi la mitad (17) son anuncios de rincón: los mismos 5 rincones salen 3 o 4 veces cada uno. Se
   suman 5 «Sigue la cadena», que ya dice el rastreador. Con dos ajustes chicos queda en ~20.
4. **Botones muertos que se ven.** El ícono de Discord del pie de la ventana (en todas las páginas) y el
   enlace de «Acerca de» no hacen nada desde la 1.5.0: `SHOW_DISCORD` no tiene quien lo escuche. De los 73
   «SIN EFECTO» de `prueba_botones`, ese es el único muerto de verdad. Los demás son a propósito o cosas del
   banco (clasificados abajo).
5. **Contradicciones y detalles en Hoy:** «Esta guía no tiene un paso para ti ahora» junto a
   «Sigue tu guía · 55 min». El título y el texto del paso dicen lo mismo («Acepta una misión aquí» dos
   veces). Además, «1 guía: síguelas». Y el pie de cada página trae «Recargar», que recarga la interfaz de
   un clic y sin preguntar.

## 2. Hallazgos, ordenados por lo que se nota

### H1. Actualizar no se nota: sin notas de versión desde la 1.4.0, y «Lo nuevo» abre lo de hace 15 versiones
- **Qué nota hoy el jugador:** actualiza a la 1.5.5, entra y ve la intro de siempre («¡De vuelta en la
  manada!», y solo si es su primera entrada del día) y el saludo de Lya. Nada le dice que hay versión
  nueva ni qué cambió. Si busca «Lo nuevo en Alfa 1.5.5» en Ajustes › Estilo y sonido y da «Ver», le sale
  «Lo nuevo en Alfa 1.4.0 · La manada firme».
- **Evidencia:**
  - `src/Alfa_Bienvenida/Novedades.lua:33`: `M.NOTAS` arranca en `{ version = "1.4.0", ... }` y no hay
    ninguna de la 1.4.1 a la 1.5.5. `docs/VERSIONES.md` y `tools/nueva_version.py` no la mencionan, así que
    nadie la actualiza. `Lya/LoNuevo.lua` sí se mantuvo (trae puntos 1.5.1–1.5.5).
  - `Bienvenida.lua:94-106` (`NotasPorVer`): sin nota de la 1.5.x da `nil` y la versión queda «vista»
    callada (`:335-339`). Medido en `analisis156_experiencia_hora.lua`: «notas abiertas: no»,
    «MIENTRAS ENTRABAS: 0 guardados» y la versión vista pasa de 1.5.4 a 1.5.5 sin que nada salga.
  - La intro ya tiene su renglón «Alfa %s ya está aquí» (`Intro.lua:311`). Solo sale si hay notas, y con
    la entrada en silencio (lo de fábrica) las notas van a «Mientras entrabas» y la intro no lleva la
    versión (`Bienvenida.lua:337-349`).
  - `Notas.lua:448-455` (`AbrirNotas(nil)`): sin notas de tu versión, abre las más nuevas que haya, o sea
    la 1.4.0. La fila «Lo nuevo en Alfa %s» (`Bienvenida/Pagina.lua:284-289` y `:593-604`) muestra 1.5.5
    en el título.
  - Hoy (escena `analisis156_experiencia_ventana.lua`, `BANCO_FIEL`, ventana de 1140x700): lo que se ve
    sin bajar son 489 px. «Para ti ahora», con las dos tarjetas «Lo nuevo para ti en 1.5.5», empieza a
    **700 px**. Hoy mide 1819 px, casi 4 pantallas.
  - La galería de CurseForge promete «Al actualizar, una ventana te cuenta qué cambió»
    (`tools/galeria.py`, `shot-notas.png`).
- **Propuesta (respeta «de inicio solo la animación», pedido de Toxic del 20/11):**
  1. Una entrada de `M.NOTAS` por versión, de 4 a 6 puntos sacados del CHANGELOG, más un guardián en
     `prueba.py` («NOTAS AL DÍA»: falla si la versión de `tools/alfa.json` no tiene nota ni puntos en
     `LoNuevo.lua`). Agregarlo también a `nueva_version.py` y `VERSIONES.md`.
  2. En la entrada en silencio, la intro del día de la actualización lleva la línea «Alfa 1.5.6 ya está
     aquí» (le basta pasarle `{ version }` a `M.Intro`; no es una ventana). Si ese día ya hubo intro, Lya
     dice una sola línea al terminar el silencio: «Alfa 1.5.6: <punto 1>. ¿Te enseño lo nuevo?», con «Ver».
  3. En Hoy, los 7 días de «Lo nuevo», una franja de una línea arriba del todo: «Nuevo en 1.5.6:
     <lo más tuyo> · Ver todo ›» con su ×. Y «Versión 1.5.6» del pie como enlace a las notas, con un
     punto mientras no las ves.
- **Cómo se va a notar:** quien actualiza lo sabe en los primeros 5 s, sin ventana encima, y llega a lo
  nuevo en 1 clic (hoy: 3 o 4 clics por Ajustes, o bajar 700 px en Hoy; y lo que abre Ajustes es de la 1.4.0).
- **Esfuerzo:** S (notas, guardián y renglón de la intro) + M (franja de Hoy). **Riesgo:** bajo. Las notas
  ya tienen su ventana, su recorrido y sus textos en inglés; hay que cuidar los 10 idiomas de los puntos
  nuevos (`textos.py generar`).

### H2. El anuncio grande tapa la flecha que estás siguiendo
- **Qué nota hoy el jugador:** va siguiendo la flecha, entra a una zona (o sube de nivel, o llega a una
  ciudad) y durante unos 6 s el anuncio queda encima de la flecha. La distancia, el paso y el «≈ 15 min a
  pie» se transparentan bajo el nombre de la zona y no se lee ni lo uno ni lo otro.
- **Evidencia:** escena `analisis156_experiencia_hud.lua` (`BANCO_FIEL`, 1365x768). La flecha ocupa
  x 582-782, y 498-628, y el anuncio grande x 259-1105, y 494-658. Cruce: **26 000 px², el 100 % de la
  flecha**. Las placas de la flecha se cruzan en 19 008 px². Capturas:
  `docs/notas-1.5.6/experiencia/anuncio-tapa-flecha.png` (con anuncio: «6427 yd», «Acepta una misión
  aquí» y «≈ 15 min a pie» transparentados bajo «Los Baldíos») y `flecha-sin-anuncio.png` (lo mismo sin
  anuncio). En el código, `Kit/Anuncio.lua:255-270` (`placa()`) y `:365-389` (`desvioPlaca`) solo apartan
  el anuncio de la **placa de llegada**, no de la flecha. `AnclaAnuncio` (`:326`) está centrada a la
  altura de la flecha de fábrica.
- **Propuesta:** que `desvioPlaca` cuente también `AlfaNavArrow` y sus placas cuando se ven: el anuncio
  baja lo justo bajo la flecha (o sube si no cabe), como ya hace con la placa de llegada. Otra opción:
  mientras dura el anuncio, la flecha se queda y el anuncio sale 150 px más abajo. Agregar la revisión a
  `prueba_140_hud.lua` («un anuncio nunca tapa la flecha a la vista»).
- **Cómo se va a notar:** la flecha nunca desaparece bajo un anuncio y se acaban los textos revueltos.
- **Esfuerzo:** S. **Riesgo:** bajo, porque es el mismo mecanismo que ya existe para la placa.

### H3. La primera hora: 37 cosas encima, casi la mitad de rincones repetidos
- **Qué nota hoy el jugador:** con los ajustes de fábrica, cada ~1,6 min sale algo: un anuncio, Lya o un
  aviso. Los rincones por los que va y viene se anuncian una y otra vez.
- **Evidencia:** `analisis156_experiencia_hora.lua` con `ANALISIS_RELOJ=1` (el reloj del juego: cada
  temporizador espera sus segundos; ver H11). Un personaje de nivel 22 que actualiza juega 60 min:
  misiones, botín, peleas, dos niveles, bolsas que se llenan y equipo que se gasta. Salida completa en
  `experiencia/primera-hora-fabrica.txt`:
  - **37 en total:** 21 anuncios (**17 de rincón**, 2 de zona, 2 de nivel) y 16 globos de Lya (12 son
    avisos de Alfa dichos por ella: 5 «Sigue la cadena», 4 de bolsas, 2 de reparar, 1 hola; 4 festejos).
  - Los 17 anuncios de rincón son **5 lugares**: Oasis Estancado y Campamento Taurajo salen 4 veces cada
    uno, y Puesto de Avanzada, Fuerte Norte y Rancho del Viento 3 veces. La causa es
    `Zonas.lua:49 REPETIR = 600` (10 min).
  - «Sigue la cadena» (`Rutas/Cadena.lua:271-287`) sale en **cada** entrega de una cadena. La misma
    cuenta ya está en el rastreador (`Ca.LineaFaltan`, `:259`).
  - Con la cuenta vieja real sin nombres (`cuenta_migracion5.lua`, Lya en «Acompáñame») salen 46 en la
    hora, 24 de Lya. Eso es elección del jugador (`primera-hora-cuenta-vieja.txt`).
- **Propuesta:**
  1. Un rincón ya anunciado no vuelve a salir en 45 min. En la escena: 17 → 5; con 30 min, 17 → 10.
     Zona, ciudad, descubrir y mazmorra siguen igual.
  2. «Sigue la cadena» solo cuando falta la última o al empezar una cadena de 3 o más. Lo de en medio
     ya lo dice el rastreador. En la escena: 5 → 2.
  3. Una sola voz al subir de nivel (H6): 2 menos.
- **Cómo se va a notar:** de 37 a unas **20** cosas por hora (−45 %), sin perder nada importante. Los
  anuncios que quedan pesan más.
- **Esfuerzo:** S. **Riesgo:** bajo. Toxic pidió anuncios en cada rincón (1.3.7) y siguen saliendo; solo no
  se repiten tan seguido. Conviene preguntarle el número (30 o 45 min).

### H4. El Discord del pie de la ventana (en todas las páginas) no hace nada
- **Qué nota hoy el jugador:** clic en el ícono morado junto a «Versión 1.5.5», o en el enlace de Discord
  de «Acerca de», y no pasa nada.
- **Evidencia:** `Kit/Armazon.lua:1529` y `motor/Alfa/UI/Options.lua:1010` emiten `SHOW_DISCORD`, y un
  `grep` en `src/` y `motor/` no encuentra a nadie que lo escuche. En Polestar lo atendía
  `UI/Report.lua:1246` (`ns.On("SHOW_DISCORD", UI.ShowDiscord)`), que se fue en la 1.5.0 (commit
  5dcac1e). `prueba_botones` lo lista como «SIN EFECTO» (`inicio > (sin texto) [Armazon.lua:1529]`). Es
  el patrón del que Toxic se quejó varias veces: «le das clic y no hace nada» (23/11, 24/11).
- **Propuesta:** un `N.Reemplazar("SHOW_DISCORD", ...)` en Núcleo que abra un diálogo del Kit con el
  enlace listo para copiar (Ctrl+C), como el campo de La Jauría. Y que `prueba_botones` falle si un evento
  `SHOW_*` que se emite no tiene quien lo escuche.
- **Esfuerzo:** S. **Riesgo:** nulo.

### H5. Hoy se contradice y repite
- **Qué nota hoy el jugador:**
  1. La tarjeta grande dice «Esta guía no tiene un paso para ti ahora: … Elige otra guía», y justo debajo
     «¿Cuánto tiempo tienes?» le arma «Sigue tu guía · Unos 27 pasos a tu ritmo · 55 min»
     (`tools/banco/shot-150-acc-letra-grande-inicio.png`).
  2. «TU SIGUIENTE PASO: Acepta una misión aquí / Acepta una misión aquí»: título y texto iguales
     (`shot-g-inicio.png`, `shot-dif-pagina-inicio.png`). El rastreador ya quita esa repetición desde la
     1.5.0 (`Rastreador.lua:1066`, `tituloRepetido`) y Hoy no.
  3. Nombre, clase y nivel salen dos veces en 200 px: en la barra de arriba y en el saludo.
- **Evidencia:** `Inicio/Tiempo.lua:213-215` (`hayGuia()` solo pregunta si hay guía, no si tiene un paso
  para ti) y `:278`.
- **Propuesta:** `hayGuia()` pide además un paso vivo (lo mismo que usa la tarjeta). Si no lo hay, el plan
  dice «Recoger misiones» o «Elegir otra guía». La tarjeta del paso usa la misma regla `tituloRepetido`
  del rastreador. El saludo deja la línea «Guerrero · Nivel 23» y pone solo la zona: libera un renglón.
- **Esfuerzo:** S. **Riesgo:** bajo.

### H6. Al subir de nivel con racha hablan dos: Lya y el anuncio, con 2 s de diferencia
- **Qué nota hoy el jugador:** «¡Nivel 24, y el anterior hace nada! ¡Auuuu, auuuu!» en el globo de Lya y,
  2 s después, el anuncio «¡Nivel 24!».
- **Evidencia:** `primera-hora-fabrica.txt`: 45:39 Lya y 45:41 el anuncio. En `Lya/Cerebro.lua:1225`,
  el camino de la racha (`Mo.Festejar`) regresa **antes** de preguntar `N.FestejoNivelCubre`
  (`:1233-1239`), que es la regla de una sola voz de la 1.4.6.
- **Propuesta:** preguntar `FestejoNivelCubre` antes del festejo de racha. Si el anuncio lo cubre, Lya
  solo aúlla y la racha va como línea del anuncio («¡dos seguidos!»).
- **Esfuerzo:** S. **Riesgo:** nulo.

### H7. «Recargar» de un clic en el pie de cada página, al lado de «Restablecer página»
- **Qué nota hoy el jugador:** el pie de Hoy, Ruta, Mundo… trae «Restablecer página» y «Recargar».
  «Recargar» es `ReloadUI()` sin preguntar (`motor/Alfa/UI/Options.lua:2982`): un clic de más y pantalla
  de carga. «Restablecer página» en Hoy (36 ajustes `inicio.*`) sí pregunta, pero es lo primero que se ve
  en la página más visitada.
- **Propuesta:** en las páginas de contenido (Hoy, Planes, Aventura, Personaje, Mundo, Oficios, Manada),
  el pie lleva solo la versión, que lleva a lo nuevo (H1), y «Cerrar». «Restablecer página» y «Recargar»
  quedan en las páginas de Ajustes, y «Recargar» solo cuando un ajuste lo pide o en el menú de Alfa.
- **Esfuerzo:** S. **Riesgo:** bajo. Revisar `prueba_botones` y `prueba_letras`, porque el pie cambia de
  forma.

### H8. «SIN EFECTO»: los 73 de `prueba_botones`, uno por uno
Corrida en `dist156-experiencia` (`experiencia/prueba-botones.txt`): 810 botones, 0 errores, 73 sin
efecto.

| Tipo | Cuántos | Dónde | Veredicto |
|---|---|---|---|
| Ícono de objeto (solo hace algo con Mayús o Ctrl+clic, para enlazar) | 24 | `Kit/Basicos.lua:1859` (Ruta › Objeto, Enciclopedia PNJ y Montura, Comercio) | a propósito |
| Pestaña o segmento que ya estaba elegido | 8 | `Kit/Basicos.lua:1118` | a propósito |
| Cabecera de una ventana del Kit (solo Ctrl+rueda) | 9 | `Kit/Ventanas.lua:260` | a propósito |
| Deslizador o su fila (solo clic derecho = de fábrica) | 10 | `Kit/Piezas.lua:1350/1364` (Comodidades, Misiones) | a propósito |
| Asa para estirar | 2 | `Bienvenida/Ventana.lua:354`, `Enciclopedia/Ventana.lua:1522` | a propósito |
| Sección o pestaña donde ya estás | 2 | `Armazon.lua:818` (Hoy), `:420` (Comodidades) | a propósito |
| Fila ya elegida, botón apagado («Reiniciar» con su ajuste apagado), × del globo de Lya sin globo | 3 | `Bloques.lua:727`, `Piezas.lua:1798`, `Lya.lua:845` | a propósito |
| Le falta algo al banco (mapa del juego, ventana ya abierta, foto de otro personaje, plan inexistente, datos de ruta) | 10 | `Mundo.lua:60`, `Rutas/Pagina.lua:130`, `Bolsas/Pagina.lua:439-440`, `Momentos.lua:1122`, `VistaArbol.lua:364/500`, `Basicos.lua:359` ×2, `Guia.lua:442` | banco |
| La segunda respuesta igual en 10 s se calla (`N.YaSeVio`): «Guíame» en dos materiales sin datos | 2 | `Comercio/VentanaOficios.lua:281` → `Li.Guiar` | detalle: la respuesta a un clic del jugador no debería callarse (`N.PidioJugador`) |
| «Quiero unirme» sin oficiales: elige el enlace y no dice nada | 1 | `Manada/Pagina.lua:426` → `IrAlDiscord` | detalle: decir «Copiado: pégalo con Ctrl+V» |
| Tarjeta «Tu sesión» de Hoy: se ilumina al pasar el ratón y no hace nada | 1 | `Inicio.lua:412-429` (`c.Luz` HIGHLIGHT sin `alClic`) | detalle: quitar la luz o abrir «Tu sesión» |
| **Discord del pie** | 1 | `Armazon.lua:1529` | **muerto (H4)** |

Además, `prueba_botones` casi no toca **Talentos (0), Bolsas (0), Bienvenida (0), Mazmorras (1), Mundo (2)
y Planes (2)**: seis páginas sin cobertura de clics. Hay 14 vacíos sin botón para seguir (p. ej. «Todavía
no tienes rutas propias», «Todo tranquilo»).
**Propuesta:** H4, los tres detalles (S) y que la prueba entre a esas seis páginas (M).

### H9. Lo que llega a medias en un aviso: «Al final: Objeto 13958 y 4 más»
- **Qué nota hoy el jugador:** «Sigue la cadena. Te faltan 2 de 3… Al final: Objeto 13958 y 4 más».
- **Evidencia:** `Cadena.lua:248-257` (`premioCorto`) usa `M.NombreObjeto`, que sin nombre da
  `Objeto %d` (`Rutas/Base.lua:204`). Con las misiones, Alfa ya cumple «nunca su número a la vista»
  (`Base.lua:212-221`). El premio del final de una cadena casi nunca está en la memoria del juego, que es
  justo el caso que `BANCO_FIEL` simula.
- **Propuesta:** sin nombre, no decir el premio (o «una recompensa») y pedirlo con `N.ObjetoListo` para la
  próxima.
- **Esfuerzo:** S. **Riesgo:** nulo.

### H10. Festejos de Lya que no suenan a festejo
- «¡Nuevo récord: 5 misiones en un día!» sale el **primer día** con Alfa: cada misión de ese día ya es
  «récord», y a la quinta lo dice (`Lya/Dia.lua:188-196`; en la escena, 20:01).
- Con 25 misiones hablan dos en 9 s: «¡25 misiones entregadas hoy!» (Cerebro) y «¡Entrega 25 misiones,
  listo! … ¿Y mi salchicha?» (`Lya/Retos.lua:134`), en `primera-hora-cuenta-vieja.txt`, 37:09 y 37:18.
- **Propuesta:** el récord solo con un récord de un día anterior. Si sale el reto de 25, el Cerebro calla
  el suyo. **Esfuerzo:** S.

### H11. (Para las pruebas) El banco junta en un instante lo que en el juego va espaciado
- `C_Timer.After(s, fn)` del banco no espera `s` (`tools/banco/api.lua:304`). La misma hora con la cuenta
  vieja dio **18 globos de Lya en 26 s** en el minuto 1; con el reloj del juego (`ANALISIS_RELOJ=1`,
  `BANCO_RELOJ_REAL`), 2 en el primer minuto. `prueba_150_primerdia` (tope de 12 en 10 min) y cualquier
  prueba de «cuánto ruido» cuentan bien el total, pero no pueden ver ráfagas.
- **Propuesta:** pasar el bloque `ANALISIS_RELOJ` de mi escena a `comun.lua` como
  `BANCO_TEMPORIZADORES_REALES` y hacer una prueba «una hora de juego»: tope de 25 cosas por hora y
  ningún minuto con más de 3. Así H3 no vuelve a crecer sin que nadie lo vea. **Esfuerzo:** M.

### H12. Detalles de texto (S, juntos)
- «1 guía: síguelas o quítalas.» (`Rutas/Pagina.lua:111`; el verbo no sigue al plural).
- Sidebar «Aventura» → página «Ruta»; sidebar «Manada» → página «La Jauría». Se entiende, pero el título
  de la página podría decir «Aventura › Ruta» para ubicar.

## 3. Lo que está bien (no tocar)
- **La entrada en silencio funciona.** En los primeros 2 minutos solo sale el saludo de Lya (y la intro una
  vez al día). Las quejas de Toxic del 20/11 («los mensajes del inicio sobran») están resueltas.
- **El primer día de quien empieza:** 3 avisos, 1 de Lya y 2 anuncios en 10 minutos
  (`prueba_150_primerdia`), muy por debajo del tope de 12.
- **Una sola voz con Lya:** 12 de 16 globos eran avisos de Alfa dichos por ella, no tarjeta y globo a la
  vez (la regla de la 1.2.5 se cumple). En «Lo importante» no platica sola.
- **Lo que Toxic ya pidió y quedó:** anuncios centrados y con placa (no el fondo oscuro difuminado), que no
  salen a la par del juego (`ZoneTextFrame`), avisos que no se pierden con la interfaz del juego (1.5.0),
  «Tu ficha» marcada en el lobo de Hoy, el ratón limpio (`RATON_LIMPIO`), sin medidor de daño de fábrica y
  el rastreador con «Letra más grande» sin textos cortados (`shot-140-hud-rastreador-letra-grande.png`).
- 810 botones clicados con 0 errores de Lua.
- Avisos con banda del módulo, apilados sin tapar al rastreador ni a la flecha (`prueba_140_hud.lua`).
- «Lo nuevo para ti» (Lya) elige por clase, oficio y nivel, y está al día en la 1.5.5. Solo falta que se vea
  (H1).
- Modo Sencillo: 5 secciones y 6 páginas, contra 7 y 14 en Completo. Es un buen corte para quien empieza.

## 4. Ideas grandes (aparte)
1. **«Lo nuevo» dentro de la intro (M):** los últimos 2 s de la intro del día de la actualización muestran
   3 íconos con lo nuevo que más te sirve (de `LoNuevoParaTi`) y «clic para ver». Es la animación que Toxic
   aceptó como única cosa al entrar, ahora diciendo qué cambió.
2. **Presupuesto de interrupciones (M-L):** `N.AlLibre`/Momentos ya ordenan lo que sale. Faltaría un tope por
   hora para lo de baja prioridad (rincones, porras de Lya, cadenas a medias), con el resto a la campanita, y
   la prueba de H11 como guardián. Se nota en sesiones largas.
3. **Hoy «arriba del pliegue» (M):** hoy los primeros 489 px son saludo (114), paso (164) y «¿Cuánto tiempo
   tienes?» (172). Si el saludo se junta con la barra de arriba (hoy repiten nombre, clase y nivel), sube
   ~120 px y «Para ti ahora» o «Mientras entrabas» quedan a la vista al abrir.

## Escenas de medición (nuevas, solo miden)
- `tools/banco/analisis156_experiencia_hora.lua`: la primera hora de quien actualiza (`ANALISIS_RELOJ=1`
  para el reloj del juego; `BANCO_GUARDADAS=tools/banco/cuentas/cuenta_migracion5.lua` para una cuenta
  vieja real).
- `tools/banco/analisis156_experiencia_ventana.lua`: dónde cae cada parte de Hoy, y secciones y páginas
  en Sencillo y Completo (`BANCO_FIEL=1`).
- `tools/banco/analisis156_experiencia_hud.lua`: el rectángulo de cada pieza del HUD, cruces entre ellas y
  con el juego, normal y con letra grande, y capturas con `BANCO_CAPTURAS` (`BANCO_FIEL=1`).

```
ALFA_DIST=dist156-experiencia python -I tools/build.py
ALFA_DIST=dist156-experiencia ANALISIS_RELOJ=1 python -I tools/escena.py analisis156_experiencia_hora.lua
ALFA_DIST=dist156-experiencia BANCO_FIEL=1 python -I tools/escena.py analisis156_experiencia_ventana.lua
ALFA_DIST=dist156-experiencia BANCO_FIEL=1 BANCO_CAPTURAS=<carpeta> python -I tools/escena.py analisis156_experiencia_hud.lua
```

Evidencia guardada en `docs/notas-1.5.6/experiencia/` (capturas y salidas).

## Para revisar en el juego
1. Actualizar y entrar: ¿algo te dice que hay versión nueva? (Hoy: no.)
2. Seguir la flecha y cruzar a otra zona: el anuncio, ¿tapa la flecha?
3. Una hora de misiones en una zona con muchos rincones: ¿cuántas veces sale el mismo rincón?
4. Clic en el ícono de Discord del pie de la ventana.
