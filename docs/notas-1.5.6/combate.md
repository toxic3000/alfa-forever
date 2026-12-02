# 1.5.6 — Equipo 4: combate, curación y La Jauría

Puntos del plan: **N5, R9, B9, COM-C11, R6 y A3**. Prueba nueva: `tools/banco/prueba_156_combate.lua`
(10 pasos; con `tools/falla_antes.py` **falla con HEAD en 8 de sus pasos** y pasa con lo de ahora).
Armado y medido en `dist156-combate`.

## Qué hice

### N5 · Peleas más tranquilas
- **El aviso para cortar suena solo si tu corte sirve para ese lanzamiento** (`src/Alfa_Combate/Corte.lua`,
  `Co.Listo`): listo, o vuelve antes de que el enemigo termine, y el juego te deja usarlo (actitud, forma,
  recurso). Suena una vez por lanzamiento: al empezar o en cuanto tu corte vuelve. Con el corte en
  recarga, la tarjeta sale **gris** («¡Está lanzando!», borde y franja apagados) con «Patada vuelve en 8 s»;
  antes gritaba «¡Córtalo!» en rojo con alerta de banda. El sonido suave de las instancias
  (`corteSonidoOculto`) también exige el corte listo (su valor de fábrica no cambió).
- **La reacción hace «ping» solo cuando sale con su texto** (`Reacciones.lua`): las pocas veces de
  `M.TextoPuede` (4 por habilidad y personaje, nunca la misma en 30 s); el ícono solo, que late, ya no
  suena. Y entre dos «ping» de reacción hay al menos `Rc.ESPERA_SONIDO` = 6 s (antes 1,5 s por habilidad).
- **Los avisos del centro en una columna con lugares fijos, sin encimarse** (de arriba abajo, CENTER):
  «¡Va por tu curandero!» 0,262 · aviso para cortar 0,200 (igual) · «¡Sal de ahí!» 0,136 · reacción colgada
  de su borde de arriba en 0,98 (crece hacia abajo) · tus efectos -92 · amenaza -122 · rotación -170 (y su
  porqué) · golpe -236 · recargas -272. Antes: Cuidar sobre Corte, Sal de ahí sobre la reacción, el porqué de
  la rotación sobre la barra de golpe, y Efectos sobre la rotación (5 pares encimados).
- **«¡Va por tu curandero!» se mueve**: `K.Movible(f, "cuidar", …)` en `Cuidar.lua` (sale en «Acomodar la
  pantalla» y con Mayús+arrastre). Cuidar y «¡Sal de ahí!» se arman al conectar (antes, solo al primer aviso:
  no se podían acomodar antes). Los M.Marco (corte, reacción…) siguen con «Mover» de Combate; quien ya
  los movió conserva su lugar.

### R9 · La rotación sin basura
- `Prioridad.lua`: la situación (`c`), las filas, la lista de salida y los vistos se **reusan**; las listas
  fijas (`FILTROS`, `LEIDOS`) y el orden (`ordenFilas`) viven fuera de la vuelta; `leer` recibe el argumento
  en vez de una función nueva; `conDeb.lista` se arma una vez. **La lista que devuelve `P.Calcular` vale
  hasta la próxima vuelta** (Rotacion.lua la lee en el momento; quien quiera guardarla, que la copie).
- `P.Enemigos()` cuenta las placas como mucho cada 0,5 s (`P.Enemigos(true)` las cuenta ya).
- Lo que el juego dice de cada recarga (`C_Spell.GetSpellCooldown`, una tabla nueva por pregunta) se
  recuerda hasta `SPELL_UPDATE_COOLDOWN`, tu siguiente lanzamiento o 1 s. Ese evento se oye solo mientras la
  rotación está a la vista (`P.OirRecargas`, desde `Rotacion.lua`). El barrido de cada ícono no se vuelve a
  poner si nada cambió (`ponerBarrido`).

### COM-C11 · Recargas largas con techo
- `Recargas.lua`: en la barra, **hasta 30 min** (`Rg.MAXIMO = 1800`) y **nunca lo de viajar** (`Rg.VIAJE`:
  piedra de hogar 8690, Retorno astral 556). Fuera: la piedra de hogar, Imposición de manos y Reencarnación
  (60 min). **No usé el «10 min» del informe**: la prueba de la 1.3.0 (`prueba_130_combate`) exige que
  Temeridad (30 min en clásico) salga, y lo mismo Muro de escudo y Renacer: son las recargas de pelea que
  más importan. La página de Combate («Tus recargas largas») dice de las que no van en la barra «Lista en
  45:10. No sale en la barra: tarda mucho en volver.» o «Tarda 60:00: no sale en la barra, solo aquí.», sin
  su interruptor (no hay barra que apagar).

### B9 · Curación según tu papel
- `Hechizos.lua`: `M.Curas()` → true/false/nil: primero tu papel en el grupo (`UnitGroupRolesAssigned`),
  luego la rama de `N.Equipo.Rama()` (si no es «fabrica»: sagrado, disciplina o restauración = curas).
  `M.Recomendado()`: si sabes que no curas, **«Solo beneficios»** (izquierdo selecciona, derecho abre el
  menú, tus beneficios con Mayús/Ctrl y la venda); si curas o no se sabe (sin talentos), «Curandero» como
  siempre.
- `Mapa.lua`: el preajuste que pone Alfa sola queda marcado (`d.preajusteAuto`). `M.RevisarPapel()` (2 s
  después de `PLAYER_ROLES_ASSIGNED`, `GROUP_ROSTER_UPDATE` o `ALFA_EQUIPO`, fuera de combate) lo cambia si
  tu papel cambió, **solo si nadie lo tocó**: cualquier preajuste elegido, un clic cambiado a mano, un mapa
  guardado (`Perfiles.UsarMapa` borra la marca) o un preajuste de antes de la 1.5.6 no se tocan. Avisa con
  «Tus clics de Curación: …» y «Ver mis clics». Caso típico: paladín al 5 empieza curando; al 10 pone sus
  puntos en Reprensión y sus clics pasan a seleccionar/menú.
- `Curacion/Pagina.lua`: «Listo para curar» solo con el preajuste de curandero.

### R6 · La página de La Jauría sin rehacerse por el reloj
- `Manada/Pagina.lua`: la firma se partió en dos. **Fija** (quién, en qué orden, con o sin distancia, las
  versiones de cada bloque…): si cambia, la página se rehace como antes. **Viva** (distancia en tramos de 10
  yd, edad de la ubicación, minuto del reloj, últimos mensajes de la Red): `P.RefrescarVivo` repinta en su
  lugar la tarjeta de arriba, las tarjetas de la manada, los bloques con hora (`CON_RELOJ`) y lo que dice la
  Red, midiendo cada pieza con su mismo ancho; si alguna cambia de alto, entonces sí se rehace entera.
  `P.Revisar()` es el reloj de la página.
- **Causa encontrada:** `Hazanas.Sumar` (la vuelta de cada minuto) llamaba `cambio()` aunque el total fuera el
  mismo: subía `Hz.version` y rehacía la página **cada minuto** (y la firma, otra vez). Ahora solo si cambió.

### A3 · La Jauría se ve viva
- **Censo** (`Censo.lua`): quien pregunta (1.5.6) manda `1k|q|w` («respóndeme a mí») y **cada lobo le
  responde por susurro**, repartido entre 2 y 30 s (antes, todos a toda la hermandad entre 2 y 10 s). A una
  pregunta de un Alfa de antes (`1k|q`) se responde como siempre. Una respuesta por susurro solo vale de alguien
  de tu hermandad (`C_GuildInfo.MemberExistsByName`) y en los 90 s después de tu pregunta. Al entrar **no se
  pregunta** si alguien de tu hermandad habló hace menos de 10 min (un /reload, otro personaje): `Ce.Fresco()`.
  «Preguntar ahora» pregunta siempre.
- **La tarjeta de arriba**: compartes, nadie se deja ver, pero el censo dice que N lobos de tu hermandad usan
  Alfa → «3 lobos de tu hermandad usan Alfa ahora. Pero no se dejan ver en el mapa…» con «Ver quiénes»
  (/alfa lobos), en vez de «Nadie de la manada a la vista».
- **Lo vacío dice cómo prenderlo**: `bloqueLista` acepta `vacioAccion` (botón dentro de lo vacío); «Las
  guaridas de la manada» sin compartir trae «Que me vean en el mapa». En «Ignorados de la manada» el botón
  «Pedir la lista» va dentro de lo vacío (era un vacío sin salida para `prueba_botones`).
- «Texto de ejemplo» **no lo ve nadie**: es un comentario de `Clan.lua`; el jugador ve la descripción del
  clan. Lo que sí falta es del clan (ver «Para el coordinador»).

## Antes y después (mismas escenas del análisis)

| Qué | Antes | Después | Escena |
|---|---|---|---|
| Sonidos de Combate en 60 s de pelea (tanque, corte en recarga) | **17** (corte 8, reacción 9) | **2** (corte 0, reacción 2) | `analisis156_combate-social_pelea.lua` |
| Avisos del centro encimados | 5 pares | 0 | `prueba_156_combate` |
| Basura de la rotación en 60 s | 3 390 KB (56 KB/s) | **349 KB (5,8 KB/s)** | `analisis156_combate-social_pelea.lua` (incluye la del juego simulado) |
| Basura propia de Alfa por vuelta de la prioridad | 6,68 KB | 0,00 KB | `prueba_156_combate` (juego que no crea tablas) |
| La Jauría abierta, manada quieta, 60 s | se rehízo 4 veces (17-23 ms cada una) | **0** | `analisis156_rendimiento_manada.lua` |
| Un lobo se mueve con la página abierta | rehacer entera, 17-23 ms | repintar en su lugar, **3 ms** | `prueba_156_combate` |
| Respuestas del censo por cada lobo que entra (40 conectados) | 39 a toda la hermandad (≈1 560 recepciones) | 39 susurros a quien preguntó (39 recepciones), en 28 s; 0 tras un /reload | `prueba_156_combate` |

## Pruebas
- **Nueva:** `prueba_156_combate.lua`: 0 errores. `falla_antes.py`: con HEAD fallan N5 (sonidos y
  encimados), R9, C11, B9, R6 y los dos de A3.
- **Escenas viejas (todas en `dist156-combate`):** las 94 que tocan Combate, Curación o La Jauría
  (`prueba_116/122/124-126`, `prueba_1xx_combate`, `prueba_137_medidor`, `prueba_combate`,
  `prueba_147_mazmorras_combate`, `prueba_130/137b/138_curacion`, `prueba_1xx_manada`, `prueba_132_cerca`,
  `prueba_14x_social`, `prueba_140_secretos`, `prueba_143_nucleo` (banda de 40), `prueba_143_opt`,
  `prueba_145_opt`, `prueba_129_optim`, `prueba_150_o3b_grupo`, `prueba_insignias`…), `prueba_letras` y
  `prueba_botones` con `BANCO_PAGINAS=combate,curacion,manada`: todo bien **salvo** lo de otros equipos (abajo).
- `revisar.py` sin errores, `sin_polestar.py` 0, `latidos.py` 0, `trampas.py` 0 nuevas, `lenguas.py --lenguas
  deDE,ruRU --estricto` 0 cortados, `textos.py estado` (lo mío completo en los 7 idiomas) y `aldia` al día.
  `fabrica.py`: lo mío sin cambios (sale `inicio.buffCada` 3 → 10, que es del equipo 3).

## Lo que no se pudo o no hice
- El «director» de la pantalla central del análisis (un solo lugar con prioridad y presupuesto de sonidos):
  quedó en lugares fijos; si dos avisos salen a la vez, cada uno en su lugar.
- B9 no cambia a quien ya tiene sus clics (no hay forma de saber si un «Curandero» de antes lo eligió la
  persona o Alfa): solo personajes nuevos para Curación y los que eligieron nada aún.
- A3: esconder las secciones que nadie de tu hermandad comparte necesita saber qué comparte cada lobo
  (propuesta abajo); no lo hice.
- `corteSonidoOculto` de fábrica sigue prendido (el análisis proponía apagarlo); con la regla de «listo» ya
  no suena con el corte en recarga.

## Para el coordinador
1. **`prueba_144_ruco.lua`** (paso 1, «¡Completaste…!» de Mazmorras) y **`prueba_148_e.lua`** (vender grises y
   reparar) fallan en el armado de hoy con los cambios de todos; no tocan mis archivos (equipos 6 y 7).
2. **`prueba_botones` con `BANCO_PAGINAS=combate`** marca como nuevos dos «sin efecto» de Lya que **también
   salen con HEAD**: `Alfa_Lya/Guia.lua | ¿Qué habilidad uso en combate?` (el «?» de la página) y
   `Alfa_Lya/Lya.lua | ic-cerrar` (tras «Probar un aviso»). Equipo 3 (Lya) o equipo 8 (`botones.py`).
3. «¡Va por tu curandero!» lo registré con `K.Movible` desde `Cuidar.lua` (orden 61). Si se prefiere en la
   lista de `src/Alfa_Bienvenida/Acomodar.lua` (equipo 3), basta agregar
   `{ "AlfaCombateCuidar", "cuidar", { orden = 61, nombre = "«¡Va por tu curandero!»", muestra = "Aquí sale «¡Va por tu curandero!».", tam = { 340, 60 } } },`
   y quitar el `K.Movible` de `Cuidar.lua` (crear()).
4. Ninguna migración ni ajuste nuevo. Textos nuevos: 11 (inglés en los `Textos.lua` y los 7 idiomas en
   `textos/<loc>/Alfa_1.5.6-combate.json`); ya corrí `textos.py generar`.
5. **Clan (`src/Alfa_Manada/Clan.lua`)**: para Toxic. La descripción y «Lo que encuentras» están marcados
   «texto de ejemplo» en un comentario (el jugador no lo ve); conviene que los confirme. `oficiales = {}` hace
   que «Quiero unirme» siempre lleve al Discord: con su permiso, poner 2-3 oficiales.
6. **Lo que pide que los dos lados prendan algo apagado** (de fábrica): ubicación (`compartir`, el mapa,
   Seguir, guaridas, llamados, plano), `guaridaAbierta`, `quienTiene` (contestar), `semanaCompartir` y
   `logrosCompartir`, `botinCompartir` (clase y nivel), `notasCompartir`/`spotsCompartir` e
   `ignoradosCompartir`. **Propuesta más simple:** una sola pregunta aparte de la ubicación, «¿Compartes con tu
   hermandad tu clase, nivel, semana y logros?» (solo hermandad, nunca dónde estás), que prende de una vez
   `botinCompartir`, `semanaCompartir`, `logrosCompartir` y `quienTiene`; y que el censo (`1k|v`) lleve un
   campo con lo que comparte cada lobo, para que cada sección diga «2 de 5 lobos comparten su semana» o se
   esconda si son 0.

## Para revisar en el juego
1. Tanquea un grupo con tu corte en recarga: la tarjeta sale gris («¡Está lanzando!» y «Patada vuelve en 8 s»)
   y **no suena**; con el corte listo, roja, «¡Córtalo!» y una alerta.
2. En una pelea larga, los «ping» de reacción solo las primeras veces que sale el texto. Si ya viste los
   textos (4 por habilidad), el ícono late sin sonido: dime si se extraña el sonido.
3. `/alfa acomodar`: «¡Va por tu curandero!» y «¡Sal de ahí!» se ven y se mueven; en pelea, ningún aviso del
   centro encima de otro (y la línea del porqué de la rotación arriba de la barra de golpe).
4. Usa la piedra de hogar: no sale el «59:12» bajo tu personaje; en Combate > «Tus recargas largas» dice
   cuánto le falta. Temeridad o Muro de escudo sí salen en la barra.
5. Con un paladín o druida nuevo para Curación y talentos de daño: izquierdo selecciona, derecho abre el menú.
6. La Jauría abierta un par de minutos: sin saltitos; las distancias cambian en su tarjeta.

## CHANGELOG
**Español**
- Peleas más tranquilas: el aviso para cortar solo suena cuando tu corte está listo (si no, sale en gris y te
  dice cuándo vuelve), y los avisos de reacción solo hacen «ping» cuando salen con su explicación. Un tanque
  pasa de 17 sonidos por minuto a 2.
- Los avisos del centro ya no se enciman: «¡Va por tu curandero!», el aviso para cortar, «¡Sal de ahí!» y las
  reacciones tienen cada uno su lugar, y «¡Va por tu curandero!» ya se puede mover en «Acomodar la pantalla».
- La ayuda de rotación ya casi no deja basura en la memoria durante la pelea (diez veces menos).
- La piedra de hogar, Imposición de manos y Reencarnación ya no se quedan una hora en la barra de recargas;
  las ves en la página de Combate.
- Curación: si haces daño (reprensión, feral, mejora, sombras) o tu grupo te da ese papel, tus clics
  seleccionan con el izquierdo y abren el menú con el derecho; lo que ya ajustaste no se toca.
- La Jauría: su página ya no da saltitos al tenerla abierta; si tu hermandad usa Alfa pero nadie se deja ver,
  te lo dice; y el censo ya no satura a la hermandad cada vez que alguien entra.

**English**
- Calmer fights: the interrupt alert only sounds when your interrupt is ready (otherwise it shows in grey and
  tells you when it's back), and reaction alerts only ping when they show their explanation. A tank goes from
  17 sounds a minute to 2.
- Center-screen alerts no longer overlap: “It's going for your healer!”, the interrupt alert, “Get out of
  there!” and reactions each have their own spot, and “It's going for your healer!” can now be moved in
  “Arrange your screen”.
- The rotation helper leaves almost no memory garbage during fights (ten times less).
- Hearthstone, Lay on Hands and Reincarnation no longer sit on the cooldown bar for an hour; you see them on
  the Combat page.
- Healing: if you deal damage (Retribution, Feral, Enhancement, Shadow) or your group gives you that role,
  left click targets and right click opens the menu; anything you already set up is left alone.
- La Jauría: its page no longer stutters while open; if your guild uses Alfa but nobody is visible, it tells
  you why; and the census no longer floods the guild every time someone logs in.
