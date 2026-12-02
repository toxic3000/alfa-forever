# 1.5.6 — Equipo 3: ruido («se nota al entrar»)

Build propio: `dist156-ruido`. Prueba: `tools/banco/prueba_156_ruido.lua` (23 pasos; **falla con HEAD en los 22
que revisan algo** y pasa con el arreglo: `python -I tools/falla_antes.py prueba_156_ruido.lua`). Evidencia en
`docs/notas-1.5.6/ruido/` (salidas de antes y después y capturas).

## Lo que se hizo

| Código | Qué | Dónde |
|---|---|---|
| EXP-H1 | Notas de versión de la **1.4.1 a la 1.5.6** (4-5 puntos cada una, del CHANGELOG, en el tono de las de antes; las de la 1.5.6 son **provisionales**, ver abajo). | `src/Alfa_Bienvenida/Novedades.lua` (`M.NOTAS`), inglés en `Bienvenida/Textos.lua` |
| EXP-H1 | «Lo nuevo en Alfa X › Ver» abre las de tu versión (ahora existen; además `AbrirNotas` elige la más nueva ≤ tu versión aunque la lista quede desordenada). Puntos con «Ver» a su página (`IR_NOTA`: ficha, rutas, mundo, mazmorras, comercio, recolección, lya, bolsas, comodidades, inicio). | `Bienvenida/Notas.lua` |
| EXP-H1 | La intro del día que actualizas dice **«Alfa 1.5.6 ya está aquí»**, aunque ese día ya hubiera salido; una sola vez por versión (`datos().introVersion`). Con la entrada en silencio (de fábrica) es lo único que sale; las notas siguen en «Mientras entrabas» y Lya lo dice al terminar el silencio. | `Bienvenida/Bienvenida.lua` (`M.VersionPorAnunciar`, `IntroToca`, `saludar`) |
| EXP-H1 | **Franja de una línea arriba de Hoy**: «Nuevo en Alfa 1.5.6: <título> · Ver lo nuevo ›» con su ×. Sale 7 días o hasta que veas las notas; clic → notas; × → no vuelve en esa versión. Nunca se corta (si no cabe, baja de renglón). | nuevo `src/Alfa_Inicio/Franja.lua` (en el .toc tras Inicio.lua), `Inicio.lua` (`P.franja`, `ordenar`, `llenarTodo`), API `AlfaBienvenida.Franja/VerFranja/CerrarFranja`, mensaje `ALFA_FRANJA` |
| EXP-H1 | **Guardián**: `python -I tools/notas_version.py --revisar` falla si la versión de `tools/alfa.json` no tiene su entrada en `M.NOTAS` (3-7 puntos, con su inglés, la primera de la lista, sin repetidas); avisa (sin fallar) si Lya no trae nada de esa versión en `LoNuevo.lua`. También lo revisa `prueba_156_ruido.lua`. | nuevo `tools/notas_version.py` |
| N1 | Un rincón no se repite antes de **30 min** (decisión de Toxic; zona y ciudad siguen en 10). | `src/Alfa_Nucleo/Zonas.lua` (`RINCON_REPETIR = 1800`) |
| N2 | «Sigue la cadena» **solo cuando falta la última** (lo de en medio ya lo dice el rastreador). | `src/Alfa_Rutas/Cadena.lua` (`Ca.AlEntregar`) |
| N3 | El anuncio grande se aparta de **la flecha y su tarjeta de viaje** (antes solo de la placa de llegada). Solo se aparta: la placa sigue siendo lo único que lo hace esperar. | `src/Alfa_Nucleo/Kit/Anuncio.lua` (`desvioPlaca(alto, ancho, soloPlaca)`, `flechaVista`) |
| N4 | Al subir de nivel con el anuncio a la vista, Lya **solo aúlla** (el «¿lo cubre el anuncio?» va antes que la racha); la racha la dice el anuncio: «¡Dos niveles seguidos!». De los hitos (10, 20, 40) solo habla si traen botón. Sin anuncio de nivel, todo como antes. | `Lya/Cerebro.lua` (`alSubir`), `Inicio/Nivel.lua` |
| N6 | Lya **ya no repite el objetivo de cada misión** (decisión de Toxic): a lo más una vez por zona y no antes de 20 min dice solo su consejito (la 2.ª línea), sin repetirlo. El resumen completo sigue en `AlfaLya.MisionEnSuVoz`. Texto del ajuste y de su pregunta a Lya al día. | `Lya/SuVoz.lua` (`Sv.DecirConsejo`, `Sv.Consejo`, `Sv.Olvidar`), `Lya/Pagina.lua`, `Lya/Textos.lua` |
| N6 | El aullido al entregar respeta «Sonidos de Alfa» (`N.SonidoPermitido`), la calma, el combate, no suena en instancias y va **uno cada 30 s** como mucho. | `Lya/Dia.lua` (`Di.PuedeAullar`) |
| N8 | «¡Repara tu equipo!» (y todo aviso de Hoy con sonido) **dicho por Lya conserva su sonido**. | `Inicio/Avisos.lua` |
| N8 | Recordatorio del buff: de fábrica **cada 10 min** (antes 3; el deslizador llega a 30) y **una vez por motivo** (no se repite hasta que lo vuelvas a tener puesto y se acabe otra vez). | `Inicio/Inicio.lua` (`buffCada = 10`), `Inicio/Recordatorios.lua` (`buffDicho`) |
| N8 | «¡Nuevo récord!» solo contra un récord de **un día anterior** (el primer día con Alfa ya no sale a la 5.ª misión). | `Lya/Dia.lua` (`h.recordPrevio`) |
| N8 | «¡25 misiones hoy!» de Lya se calla si esa entrega cumple el reto de la semana (habla el reto). | `Lya/Cerebro.lua`, `Lya/Retos.lua` (`Re.Festejando`) |
| B4 | Nunca el número de un objeto: «Sigue la cadena» espera el nombre del premio (`N.ObjetoListo`, hasta 3 s) y si no llega sale sin el premio; la línea del rastreador y la ventana de la cadena no dicen el premio hasta saber su nombre (se pide y la ventana se rehace). «Recetas que buscas» (RecetasManada) igual. «Conviene más» del globo no sale sin nombre (se pide para la próxima). **`Rutas/Base.lua` no se tocó** (se usa `M.NombreConocido`, que ya existía). | `Rutas/Cadena.lua`, `Comercio/RecetasManada.lua` (`avisoConNombre`, junto a las líneas «#id»), `Comodidades/Mejoras.lua` (la línea «#id») |
| B7 | La guía terminada se festeja: Lya escucha **`ALFA_GUIA_FIN`** (lo emite `MotorPasos.lua:865`, una vez por guía) además del viejo `GUIDE_COMPLETED`; solo si está terminada de verdad (`AlfaRuta.GuiaTerminada`, sin omitidos) y no es un plan de «Mis rutas». No hizo falta pedir un evento nuevo. | `Lya/Festejos.lua` (`Fe.AlTerminarGuia`) |
| B8 | Hoy no se contradice: «Sigue tu guía» en tu plan solo si la tarjeta tiene un paso para ti (la misma regla); si no, «Recoge misiones nuevas». Y el paso ya no repite su título («Acepta una misión aquí / Acepta una misión aquí»). | `Inicio/Tiempo.lua` (`hayGuia`, `T.HayGuia`), `Inicio/Inicio.lua` (`tarjetaPaso`) |
| EXP-H8 (detalle de mi archivo) | La cifra «Tu sesión» de la portada ya no se ilumina si no tiene clic. | `Inicio/Inicio.lua` (`LlenarCifras`) |
| Lya | Un punto de «Lo nuevo para ti» de la 1.5.6 (provisional, lo del ruido). | `Lya/LoNuevo.lua` |

### Pedidos del coordinador (del equipo 6 y del 5), hechos

| Código | Qué | Dónde |
|---|---|---|
| B6 | `AlfaLya.Decir` pasa `enMazmorra`: el consejo de cada jefe (Mazmorras/AntesDelJefe.lua) ya sale dentro de la mazmorra. | `Lya/Cerebro.lua` (`API.Decir`) |
| N7 | Ya adentro, Hoy no revisa otra vez lo que falta si Mazmorras está (ella avisa en la entrada, `Cotejo.lua`, y su tarjeta dice «Te falta: …»); sin Mazmorras, como antes. Entrar = 1 aviso y 1 sonido. | `Inicio/Listo.lua` (`alEntrar`) |
| N7 | «Tu primera mazmorra» se escribe en tu historia **al salir** (callada: el festejo es el de «Tu primera mazmorra terminada»), no al entrar; y si la tarjeta de la vuelta ya contó el final (`AlfaMazmorras.UltimoFin()`, hace < 15 min), Lya no lo cuenta otra vez (queda en tu historia). | `Lya/FinMazmorra.lua` (`anotarPrimera`, `finYaContado`, `Fm.Salir`) |
| G4 | El plan de «¿Cuánto tiempo tienes?» resta los minutos de caza (2.º valor de `AlfaRuta.Estimado()`) al sacar minutos por misión. | `Inicio/Tiempo.lua` (`T.MinPorMision`) |
| C1 | El «?» de una página (Pregúntale a Lya) avisa `ALFA_LYA_RESPUESTA` al contestar: `prueba_botones` ya lo ve como respuesta. | `Lya/Guia.lua` (`decir`) |
| — | (4, opcional) el anuncio grande de Zonas al entrar a una mazmorra de grupo: **lo dejé**. Es la animación que Toxic pidió para las mazmorras (1.3.7) y no cuenta como aviso; la tarjeta de Mazmorras es el aviso útil. Si se quiere quitar: `Z.Mazmorra` en `Zonas.lua:665`, `if tipo == "party" and rawget(_G, "AlfaMazmorras") then return false end`. | — |
| — | La × del globo de Lya tras «Probar un aviso» (`Lya/Lya.lua:845`) **sí responde**: cierra con un fundido que el banco no corre (`tools/banco/mock.lua:409`, `CreateAnimationGroup` comodín). No cambié el fundido por la prueba: es del equipo 8 (que `Play` llame su `OnFinished`) o una línea «a propósito» en `tools/botones.json`. | — |
| — | `prueba_130_rutas` y `prueba_143_rutas`: fallaban por las reglas nuevas de `Cadena.lua` (B4 y N2); ya las ajusté y pasan (ver «Pruebas»). `Cadenas.lua` no se tocó. | — |

Textos nuevos: inglés en `Bienvenida/Textos.lua` (85), `Inicio/Textos.lua` (7), `Lya/Textos.lua` (1 + 2 cambiados).
Traducciones en `textos/<loc>/Alfa_1.5.6-ruido.json` (92 claves × 7 idiomas) y `textos.py generar` corrido:
`estado` 14712/14712 en los 7, `aldia` al día.

## Antes y después (medido)

| Escena | Antes (1.5.5 / HEAD) | Después |
|---|---|---|
| `analisis156_experiencia_hora.lua` (`ANALISIS_RELOJ=1`): la primera hora de quien actualiza | **37** cosas (21 anuncios, 16 de Lya); 3 minutos con 3 o más | **29** (19 anuncios, 10 de Lya); 1 minuto con 3 |
| … de ellas: rincones | 17 | 15 (ver nota) |
| … «Sigue la cadena» | 5 (dos con «Objeto 13958/13473/15704») | 0 |
| … récord del primer día / racha de Lya al nivel 24 | 1 / 1 | 0 / 0 |
| … «Lo nuevo en Alfa 1.5.6» (Lya, al terminar el silencio) | 0 (nada decía que hubo versión nueva) | 1 (a propósito) |
| `analisis156_combate-social_lya.lua`, hora 1 («Acompáñame» + aullido, como Toxic) | **14** globos (12 repiten el objetivo) | **3** (las porras de 5, 10 y 15 misiones) |
| … hora 2 («Lo importante») | 3 (el «¡25 misiones!» dos veces en 9 s) | 2 |
| `analisis156_experiencia_hud.lua` (`BANCO_FIEL=1`): anuncio grande sobre la flecha | 26 000 px² (el 100 % de la flecha; anuncio y 494-658, flecha y 498-628) | **0** (el anuncio baja a y 328-492; captura `ruido/anuncio-bajo-flecha.png`) |

**Nota sobre la meta de ~20 en la hora:** quedan 29. La escena del análisis, entre los minutos 25 y 45, cambia la
zona a Vallefresno pero sigue mandando rincones con nombres de Los Baldíos: para Alfa son lugares nuevos
(«Vallefresno / Oasis Estancado»), así que 5 de los 15 rincones son primeras visitas de verdad para la regla.
Los otros 10 son 5 primeras visitas y las mismas 5 pasados 30 min (permitido por la decisión de Toxic). La cifra
de ~10 rincones del análisis cuenta los rincones solo por su nombre; con esa cuenta la hora quedaría en 24. No
cambié la clave a solo el nombre porque en el juego un rincón de otra zona es otro lugar y no cambiaría nada
real. Lo que queda son anuncios de zona y nivel, bolsas, reparar, «10 misiones» y un logro, todos con motivo
nuevo. Sonidos en la escena de Lya: siguen 30 en la hora 1 porque Toxic tiene el aullido prendido y las entregas
van cada 4 min fuera de combate (el banco anota 2 por aullido porque prueba los dos sonidos); ahora calla con
los sonidos apagados, en combate, en calma y en instancias (lo revisa la prueba).

## Pruebas

- **Nueva:** `prueba_156_ruido.lua`, 23 pasos (H1 ×3, N1, N2, B4 ×2, N3 en 1365x768, N4, N6 ×2, N8 ×4, B7, B8 ×2,
  G4, B6, N7 ×2 y el ratón). `falla_antes.py`: «sí falla con HEAD» en **los 22 que revisan algo** (46 errores en
  HEAD, 0 ahora).
- **Escenas viejas corridas (todas bien):** prueba.lua, prueba_127.lua, 127_lya, 127_rutas, 128_rutas, 129_inicio,
  129_lya, 129_rutas, 130_lya, 130_rutas, 131_rutas, 131_varios, 132_hoy, 132_manada, 132_rutas, 133_entrada,
  133_personaje, 133_rutas, 137_anuncios, 137_hoy, 137_momentos, 137_nivel, 137_revision, 137b_notificaciones,
  137c_mundo, 137c_ventana, 138_avisos, 138_mundo, 139_bandos, 139_interfaz, 139_misiones, 140_anuncios,
  140_dia, 140_hud, 140_interfaz, 140_misiones, 140_revision2, 140_ventana, 141_mover, 142_rutas, 143_lya,
  143_rutas, 145_oro, 145_ux, 146_nivel, 147_aprende, 148_bienvenida, 148_g, 149_c, 149_g, 149_rutas,
  150_primerdia, 155_detalles, prueba_letras; y tras los pedidos del coordinador: 124, 125, 128_lya, 129_inicio,
  131_nucleo, 133_manada, 137_mundo, 143_uxa, 147_c, 150_social, 155_seguir, **156_forever** (la del equipo 6) y
  `prueba_botones` de Hoy (0 errores; «Tu sesión» sigue en «sin efecto»: ya no se ilumina, solo enseña su ayuda
  — para `tools/botones.json` del equipo 8: «a propósito»).
- **Escenas viejas que cambié a la regla nueva** (decisiones de Toxic / plan): `prueba_127_lya.lua` (la racha de
  Lya se prueba con el anuncio de nivel apagado), `prueba_130_lya.lua` (al tomar una misión, su consejito y no el
  objetivo; `Sv.Olvidar`), `prueba_130_rutas.lua` (el premio de la cadena con `NombreConocido`),
  `prueba_143_rutas.lua` (el aviso de la cadena, antes de la última), `prueba_149_c.lua` (la intro de una vez al
  día, con la versión ya vista), `prueba_128_lya.lua` («Tu primera mazmorra» al salir) y `prueba_129_inicio.lua`
  (adentro, Hoy revisa solo si Mazmorras no está; se prueban los dos casos).
- Revisiones: `revisar.py` sin errores, `sin_polestar.py` 0, `globales.py` 0, `latidos.py` 0, `claves.py` 0 nuevas,
  `trampas.py` 0 nuevas, `textos.py estado/aldia` al día, `notas_version.py --revisar` «NOTAS AL DÍA».
  `fabrica.py`: 1 cambio, **`inicio.buffCada` de 3 a 10, a propósito** (a quien nunca lo movió le toca el nuevo:
  es justo el arreglo; no hace falta migración).

## Lo que no se pudo / no se hizo

- La meta de ~20 en la hora: 29 (ver la nota de arriba).
- H5.3 (nombre, clase y nivel dos veces en la portada de Hoy): no está en el plan (B8 solo pide la contradicción y
  la repetición); lo dejé para no mover la portada que revisan `prueba_142_portada` y la galería.
- «La plática con su propio espacio» (C2.2) no era parte de N6: la plática sigue sin salir en esa escena (los 3
  globos que quedan son porras).
- `motor/Alfa/UI/Novedades.lua` y `Momentos.lua` no necesitaron cambios.

## Para el coordinador

1. **Engancha el guardián a `tools/prueba.py`** (es de calidad): correr `python -I tools/notas_version.py --revisar`
   y fallar con su código 1; imprime `NOTAS AL DÍA: …` o `NOTAS FALTA: …`. Sugerido también en
   `tools/nueva_version.py` (agregar arriba de `M.NOTAS` una entrada vacía de la versión nueva, o avisar) y en
   `docs/VERSIONES.md` paso 1: «agrega la entrada de la versión en `src/Alfa_Bienvenida/Novedades.lua` (`M.NOTAS`,
   4-6 puntos del CHANGELOG), su inglés en `Bienvenida/Textos.lua` y sus traducciones; y un punto de Lya en
   `Lya/LoNuevo.lua`».
2. **Completa las notas de la 1.5.6** (`src/Alfa_Bienvenida/Novedades.lua`, la primera entrada, marcada
   PROVISIONAL): el título «Se nota al entrar» es provisional (cámbialo por el del CHANGELOG) y los 4 puntos son
   solo de este equipo. Agrega lo más visible de los demás (sin congelones, minimapa con hierbas y minas, la guía
   sin pasos imposibles…), hasta 6-7 puntos, con su inglés y sus 7 traducciones. Si cambias el texto de un punto,
   cambia su clave en `textos/<loc>/Alfa_1.5.6-ruido.json` (o usa `tools/renombrar_texto.py`). Igual el punto de
   Lya de la 1.5.6 en `Lya/LoNuevo.lua`.
3. `python -I tools/fabrica.py --aceptar` al cerrar: `inicio.buffCada` 3 → 10 es a propósito (N8).
4. `python -I tools/mapa.py` (archivos nuevos: `src/Alfa_Inicio/Franja.lua`, `tools/notas_version.py`).
5. **H12, textos en archivos de otros:** `src/Alfa_Rutas/Pagina.lua:111` «1 guía: síguelas o quítalas.» → con
   `N.Plural`: «1 guía: síguela o quítala.» / «%d guías: síguelas o quítalas.» (equipo 5). Barra lateral
   «Aventura» y página «Ruta» (`motor/Alfa/UI/Options.lua`, equipo 8): el título podría decir «Aventura › Ruta».
6. **Escenas que fallan y no son de este equipo** (en `dist156-ruido`, con lo de todos en el árbol):
   `prueba_133_hoy.lua` «al entrar salieron avisos: ¿Te pongo al día?» (sale de `src/Alfa_Rutas/AlDia.lua`, G2,
   equipo 5: debería esperar al fin del silencio de la entrada, `N.GuardarAlEntrar`/`N.AlLibre`) y
   `prueba_137_cierre.lua` «Cocina no guarda el pescado de respaldo» (oficios/pesca, equipos 5/7).
7. **Traducciones (aviso de los traductores):** la clave «Tranquilo» la comparten Builds («Steady») y
   «¿Cuánto ruido?»; en frFR/ruRU/koKR/zhCN el que gana puede ser el de Builds («Prudent», «Спокойно», 안정형, 稳健)
   y salir en el ajuste de ruido. Lo mismo «Todo» en koKR. Conviene separarlas con contexto
   (`L["Tranquilo [ruido]"]`, `docs/IDIOMAS.md`) — los archivos no son de este equipo.
8. Las capturas `tools/banco/shot-156-hud-*.png` (salidas sin seguimiento de la escena del análisis) quedaron con
   el «después» al volver a correr la escena; la de antes está en `docs/notas-1.5.6/experiencia/`.

## Para revisar en el juego

1. Instala sobre la 1.5.5 y entra (aunque ya hayas entrado hoy): la intro dice «Alfa 1.5.6 ya está aquí». En Hoy,
   arriba de todo, la franja «Nuevo en Alfa 1.5.6: …»; clic → las notas de la 1.5.6; la × la quita.
2. Ajustes > Estilo y sonido > «Lo nuevo en Alfa 1.5.6 › Ver»: abre las de la 1.5.6 (antes las de la 1.4.0).
3. Sigue la flecha y cruza a otra zona: el anuncio grande sale debajo de la flecha, sin tapar la distancia ni el paso.
4. Una hora de misiones en una zona: el mismo rincón no vuelve antes de 30 min; «Sigue la cadena» solo antes de la
   última; ningún aviso dice «Objeto 1234».
5. Lya en «Acompáñame»: al tomar misiones ya no repite su objetivo (a ratos un consejito); con «Sonidos de Alfa»
   apagados o en pelea, el aullido al entregar no suena.
6. Sube dos niveles seguidos: el anuncio dice «¡Dos niveles seguidos!» y Lya solo aúlla. Termina una guía: Lya lo
   festeja en tu historia.
7. Entra a una mazmorra con lo que te falte (comida, reparar): un solo aviso (el de Mazmorras); apunta a un jefe:
   Lya dice su consejo; al salir, Lya no repite el final que ya dijo la tarjeta de la vuelta.

## CHANGELOG

**Español**
- Al actualizar Alfa ya sabes qué cambió: la intro te dice qué versión llegó (aunque ya la hubieras visto ese día), Hoy trae arriba una franja con lo nuevo y «Lo nuevo en Alfa» abre las notas de tu versión (antes abría las de la 1.4.0). Ya están también las notas de la 1.4.1 a la 1.5.5.
- Menos ruido: el mismo rincón se anuncia a lo más una vez cada 30 minutos, «Sigue la cadena» sale solo cuando te falta la última misión y el anuncio grande se aparta de tu flecha en vez de taparla.
- Al subir de nivel habla uno solo: con dos niveles seguidos lo dice el anuncio («¡Dos niveles seguidos!») y Lya solo aúlla.
- Lya en «Acompáñame» ya no te repite el objetivo de cada misión (eso lo dice tu guía): de vez en cuando te da un consejito. Su aullido al entregar respeta los sonidos apagados, la calma y las peleas, y suena uno cada 30 segundos como mucho.
- «¡Repara tu equipo!» dicho por Lya ya suena; el aviso de tu mejora de clase sale una vez cada vez que se te acaba y a lo más cada 10 minutos (antes cada 3); el «¡Nuevo récord!» ya no sale en tu primer día con Alfa y el «¡25 misiones hoy!» no se encima con el reto de la semana.
- Terminar una guía se festeja otra vez: Lya lo escribe en tu historia.
- Hoy ya no se contradice: si tu guía no tiene un paso para ti, tu plan te propone recoger misiones en lugar de «Sigue tu guía», y tu siguiente paso ya no dice lo mismo dos veces.
- Ningún aviso dice el número de un objeto: «Sigue la cadena», las recetas de la manada y «Conviene más» esperan su nombre.
- Dentro de una mazmorra Lya ya te da el consejo de cada jefe; al entrar ya no te avisan dos veces de lo que te falta, y al salir Lya no vuelve a contar el final que ya te contó Mazmorras («Tu primera mazmorra» queda en tu historia al salir).
- El plan de «¿Cuánto tiempo tienes?» ya no cuenta el rato de cazar para subir de nivel como si fuera de misiones.

**English**
- When you update Alfa you know what changed: the intro tells you which version arrived (even if you already saw it that day), Today shows a strip with what's new at the top, and "What's new in Alfa" opens your version's notes (it used to open 1.4.0's). The notes for 1.4.1 to 1.5.5 are there too.
- Less noise: the same spot is announced at most once every 30 minutes, "Follow the chain" only shows when the last quest is left, and the big announcement moves out of your arrow's way instead of covering it.
- Leveling up gets a single voice: with two levels in a row the announcement says it ("Two levels in a row!") and Lya just howls.
- Lya in "Keep me company" no longer repeats each quest's objective (your guide already says it): now and then she gives you a little tip. Her turn-in howl respects muted sounds, quiet mode and fights, and plays at most once every 30 seconds.
- "Repair your gear!" said by Lya now makes its sound; your class buff reminder shows once each time it runs out and at most every 10 minutes (it was 3); "New record!" no longer shows on your first day with Alfa, and "25 quests today!" no longer overlaps the weekly challenge.
- Finishing a guide is celebrated again: Lya writes it in your story.
- Today no longer contradicts itself: if your guide has no step for you, your plan suggests picking up quests instead of "Follow your guide", and your next step no longer says the same thing twice.
- No alert shows an item's number: "Follow the chain", the pack's recipes and "Better choice" wait for its name.
- Inside a dungeon Lya now gives you each boss's tip; entering no longer warns you twice about what you're missing, and when you leave Lya doesn't retell the ending Dungeons already told you ("Your first dungeon" goes into your story when you leave).
- The "How much time do you have?" plan no longer counts grinding time to level up as if it were quest time.
