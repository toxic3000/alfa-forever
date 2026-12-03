# 1.5.7 — Equipo 2 (plano): el plano de la mazmorra

Pedido de Toxic: «mejorar el mapa de mazmorras». El análisis (`analisis-mapa.md`) encontró que **WoW Forever no
trae ningún plano de mazmorra**: la M abría una caja vacía, la brújula nunca apuntaba y en una de Forever decía
«¡Ya cayeron todos los jefes!» sin pelear. Ahora Alfa dibuja su propio plano con sus datos y nada promete lo que no hay.

Archivos (dueño): `src/Alfa_Mazmorras/MapaDentro.lua`, `Brujula.lua`, `Capa.lua`, `Piezas.lua`;
`tools/texturas_alfa.py` (+ `motor/Alfa/Media/UI/ic-jefe.tga`). Toque fino: `Vista.lua` (las 2 líneas de «Mapa por
dentro» / «Ver el mapa»), `src/Alfa_Lya/Guia.lua` (`existe` de la pregunta del mapa), `src/Alfa_Bienvenida/EscritorioPaneles.lua`
(el panel del mapa), `Textos.lua` de Mazmorras y de Bienvenida (bloques `-- 1.5.7 (plano)`).
Textos: `textos/<loc>/Alfa_1.5.7-plano.json` (40 textos × 7 idiomas; `textos.py generar` corrido, `aldia` bien).
Prueba nueva: `tools/banco/prueba_157_plano.lua` (12 pasos, `-- banco: BANCO_FIEL=1`).

## Qué se hizo

### H1 · Nada promete un plano que no existe
- `Md.HayPlano(key | s)` (MapaDentro.lua): el plano del juego (solo de la mazmorra donde estás) o el de Alfa
  (`Md.PlanoPropio`). También `AlfaMazmorras.HayPlano(key)` y `AlfaMazmorras.VerJefes(key)` para los otros addons.
- La M solo abre el mapa de Alfa si hay plano (`Bj.Teclas`); se vuelve a decidir si los datos o los jefes llegan
  después (`D.AlCambiar("jefes"|"entrada")`) o si la sonda aprende un plano.
- El botón «Mapa de Alfa de esta mazmorra» del mapa del juego (`Md.RevisarBotonMapa`), «Mapa por dentro» de la página y
  «Ver el mapa» de la tarjeta de entrada (`Vista.lua`), la pregunta de Lya (`Guia.lua`, `existe`) y el panel del
  Escritorio («Abrir el mapa» o, sin plano, «Ver sus jefes»): solo con plano.
- El subtítulo de la ventana dice lo que hay («El plano de Alfa: sus jefes en orden y tu avance», «Su camino de jefes,
  con tu avance»…). Sin plano ya no culpa al juego: «Alfa aún no tiene el plano de esta mazmorra», con «Ver sus jefes»
  (antes «Ver su camino»). `Md.OfrecerPrimeraVez` queda solo para un plano del juego: el de Alfa ya lo ofrece la tarjeta
  de entrada (una sola voz al entrar).
- Un clic en la brújula sin plano abre sus jefes en la página (antes, la caja vacía).

### H2 · El plano propio de Alfa
- `Md.PlanoPropio(key) -> pp` arma el plano una vez por mazmorra (caché; se olvida si cambian los datos o los jefes):
  1. del paquete del equipo 1, `AlfaDatos.PlanoMazmorra(key | mapa)` (lugar y altura de cada jefe, su ala y la entrada
     por dentro de cada ala), emparejado con `D.Jefes` por encuentro (también los números del juego, `juego`) o PNJ;
  2. si el paquete no lo trae, del lugar del jefe en `AlfaDatos.Mundo(npc)` dentro de la instancia (respaldo);
  3. de lo que Alfa aprende con la sonda (H7) si el juego da tu posición dentro (`Md.AprenderJefeMundo`,
     `Md.AprenderEntradaMundo`, en `AlfaNucleoDB.mazmorras.jefesMundo/entradaMundo`): así sale el plano de las de Forever.
- El acomodo es de aquí: el norte arriba, una proporción que cabe en la ventana (0,8 a 2,2), margen, y los jefes que
  quedan encimados se apartan un poco («el orden y el lugar, no la yarda exacta»).
- Sus «pisos» (el selector de arriba): los niveles por altura (saltos de más de 18 yd, como mucho 3: «Abajo», «En
  medio», «Arriba»; con 4 o más, «Piso N») o las alas si la mazmorra tiene partes lejos (Monasterio 4, La Masacre 3,
  Naxxramas y el Templo de AQ 2: «Parte N»). Los niveles comparten el plano: los jefes de otro nivel salen tenues
  (y su globo dice en qué nivel están); cada ala tiene el suyo.
- Usan números negativos en lugar de un uiMapID (`-(instancia × 100 + i)`, `Md.EsPropio`): el lienzo, los pines
  (`Bj.Pines`), la entrada (`Bj.Entrada`), «Vas por aquí» (`Bj.Donde`) y la brújula los tratan igual que un plano del juego.
  `Bj.DelJuego`, `Bj.Enlace` y `Bj.RevisarJefesDelJuego` no le preguntan nada al juego con ellos.
- El lienzo sin arte: un tablero con rejilla tenue (`c:PonerRejilla`), su orilla y la leyenda «Plano de Alfa, sin paredes».
- La brújula apunta en el plano desde el último jefe vencido o la entrada, con la proporción del plano (`Bj.Rumbo(desde,
  hacia, ax, ay)`), y dice «Hay que subir» / «Hay que bajar» por la altura (y el globo de cada jefe: «Desde el jefe
  anterior, hay que subir»). Un jefe sin lugar en los datos (el 2.º de las Minas): «Alfa aún no sabe dónde está este
  jefe: sigue el orden de sus jefes», sin inventar un rumbo.
- El panel del Escritorio ahora enseña los jefes en su plano (antes no le pasaba la mazmorra al lienzo: `c:Ver(s)`).
- 26 de las 30 mazmorras tienen plano de Alfa; las 4 de Forever, cuando la sonda aprende sus jefes.

### H3 · La brújula honesta
- `Bj.Cuenta(key) -> vencidos, total | nil, aprendiendo`, `Bj.Siguiente(key)`, `Bj.Vencido(key, jefe)`: de `M.Vuelta`
  (equipo 3, la vuelta de ahora) y, sin ella, de lo de siempre. El total solo si de verdad se sabe.
- «¡Ya cayeron todos los jefes!» solo con `vencidos >= total > 0`. Sin total: «Alfa aprende sus jefes al pelear con ellos:
  llevas N.»; con total pero sin conocer a los que faltan: «Alfa aún no conoce a los que faltan…». `Md.TextoAvance` igual.
- Sin rumbo, el aro y N/O/S/E se van y queda una medalla con el número del siguiente jefe (la palomita si cayeron
  todos; la calavera si no se sabe).
- Con tu posición pero sin tu rumbo: «Desde donde estás, el siguiente jefe queda…».

### H9 · Detalles del lienzo
- Calavera propia `ic-jefe` (`tools/texturas_alfa.py`, `UI_GLIFOS`; antes la mira `ic-raros`). Pendientes en el color
  del texto (antes rojo), el siguiente resaltado, el final dorado, los vencidos apagados con palomita; pines un poco más
  grandes (22/26/28).
- El número siempre: en el camino de abajo (`Piezas.lua`) la medalla dice «3» y en modo historia se esconde el nombre
  («?»), no el orden; en el plano, el que aún no vences va sin nombre.
- «¿Por qué aproximado?» solo cuando hay algo aproximado (`d` existe).
- Arrastrar mueve solo el lienzo (`c:Mover`); `Md.Acomodar` recoloca solo si cambió el tamaño.
- «Centrar en mí» con `ic-personaje`, el mismo que el mapa del mundo (equipo 8 lo cambió; `prueba_147` U51 pide el mismo);
  sale solo si se sabe dónde estás.

### P2 (y la parte de P5 de la brújula) · La brújula como rastreador de la vuelta
- Una línea más: «Llevas 18:32 · récord 13:09 · misiones 1 de 3» (`Bj.LeerVuelta`: `Vu.Tiempo/Record/Misiones` si la
  vuelta abierta es de esta mazmorra; si no, `M.Crono` y las misiones de la línea en vivo, leídas fuera de combate y a lo
  más cada 15 s). Se lee otra vez a los 5 s o cuando cambia (un jefe, tus misiones, un ajuste); el reloj
  (`N.Cada("mazmorras.brujulaReloj", 1, Bj.TicReloj)`) solo cambia el texto, y solo con la placa a la vista.
- Al pasar el ratón (fuera de combate; en combate la placa no toma el ratón): sus jefes con «vencido» / «sigue» y tu
  intento, tus misiones de aquí con «lista», la hora (`Cr.Linea`) y el consejo del siguiente jefe.
- Ajuste nuevo `mazmorras.brujulaVuelta` (de fábrica `true`, `N.Fabrica` en Brujula.lua).

### H5 · Las entradas vuelven al mapa del mundo
- `Capa.lua` publica `maps.dungeons` (mapa del juego y mapa de Alfa, interruptor `maps.dungeonPins` = «Entradas de
  mazmorras»), sin el minimapa (ya tiene `mazmorras.entradas`). Globo: niveles, «Ya la completaste» / «N de M jefes» /
  «N jefes», y «Clic: su página en Alfa · Mayús+clic: la flecha te lleva». Las de Forever salen cuando Alfa sabe su
  entrada (`D.AprendidasLeer(key).entrada`, la del equipo 3). Una cuenta nueva sin entradas guardadas: si los datos ya
  están cargados, `D.Lista` las guarda (nada se carga al entrar).

### H7 · ¿Alfa sabe dónde estás dentro?
- `Bj.Sonda(motivo, encuentro)`: al entrar, tras recargar y al empezar cada pelea con un jefe; `UnitPosition("player")`
  y `GetPlayerFacing` con `pcall` y sin nada secreto. Anota por mazmorra en `AlfaNucleoDB.mazmorras.sonda[key] =
  { t, pos, inst, cara, mapa, motivo, veces }` (otra vez si cambia la respuesta). `Bj.LeerSonda(key)`.
- Si la da (y es de ESA instancia), el plano marca «estás aquí» con tu flecha (`Md.PosicionPropia`, el piso por tu
  altura: `Md.VistaDondeEstas`), «Centrar en mí», la brújula gira contigo, y Alfa aprende dónde empieza cada pelea y
  dónde apareces (el plano de las de Forever).
- `/alfa confirmar`: punto nuevo «¿Alfa sabe dónde estás dentro de una mazmorra?» (`mazmorras.posicion`); los de
  «jefesPlano» y «pisos» se reescribieron para el plano de Alfa (ya no hay plano del juego que mirar).

## Antes y después (banco, mismas escenas del análisis; `dist157-plano`)

| Medida | Antes (análisis / HEAD) | Después |
|---|---|---|
| Mazmorras con plano en el juego de Forever | 0 de 30 | **26 de 30** (plano de Alfa) |
| La M en las Minas | caja vacía | el plano de Alfa (2 niveles, 6 de 7 jefes, la entrada) |
| La M en el Salón (sin nada aprendido) | caja vacía | la M es del juego |
| Brújula en el Salón, cuenta nueva / con «4 jefes» | «¡Ya cayeron todos!» / «0 de 4 — ¡Ya cayeron todos!» | «Alfa aprende sus jefes…» / «0 de 4 · Alfa aún no conoce a los que faltan…» |
| Brújula con flecha en las Minas | nunca | desde la entrada y desde el último jefe |
| Pines de «maps.dungeons» en el mapa del mundo | 0 | 25 (las 30 guardadas con lugar) |
| Un cuadro de arrastre del plano | 0,52 ms y 21 KB | **0,03 ms y 0,27 KB** (plano simulado del juego); 0,017 ms y 0,22 KB (plano de Alfa) |
| Abrir el mapa la 1.ª vez (Minas) | 4,0 ms y 713 KB (caja vacía) | 5,0 ms y 1 044 KB (con el plano dibujado) |
| Armar el plano de Alfa | — | Minas 0,08 ms y 12,6 KB; las 30 seguidas 5 ms y 851 KB (una vez por mazmorra) |
| `Md.HayPlano` (con caché) | — | 0,015 ms y 3 KB |
| `Bj.Pintar` (con posición, cada 2 s) | 18 KB por repinte | 0,25 ms y 21,6 KB (con la línea de la vuelta, leída cada 5 s) |
| El reloj de la brújula | — | 0,005 ms y 0,08 KB por segundo |
| 60 s quieto dentro con mapa y brújula, sin posición | igual que la base | igual que la base (sin relojes nuevos más que el de 1 s) |
| 60 s caminando con posición, mapa y brújula (plano simulado) | +0,67 MB/min, +20 ms/min | +0,74 MB/min, +27 ms/min (dos corridas) |

(El banco mide con mucho ruido: la «base» de 60 s varió de 428 a 714 ms entre corridas.)

## Pruebas
- `prueba_157_plano.lua`: **falla con HEAD** (`tools/falla_antes.py`: «sí falla con HEAD», 6 pasos) y pasa con lo mío.
  Pasos: H2 (plano, M, pines numerados con `ic-jefe`, sin rojo, camino, niveles, leyenda), H2/H3 (jefe sin lugar sin
  rumbo; flecha desde el último jefe, «Hay que bajar», aro), panel del Escritorio con sus jefes, H9 (arrastrar sin
  recolocar; modo historia), P2 (la línea, el reloj, el globo, el ajuste, en combate sin ratón; «Llevas · récord ·
  misiones» con la vuelta del equipo 3), H3 (`¡Ya cayeron todos!` solo con total y todos), H1/H3 en el Salón (sin plano:
  M del juego, tarjeta sin «Ver el mapa», botón del mapa del juego oculto, brújula honesta con medalla, ventana honesta
  con «Ver sus jefes»), H7 (sonda sin y con posición, plano del Salón aprendido con flecha y «Centrar en mí», otra
  instancia no cuenta, punto en `/alfa confirmar`), H5 (25 entradas en el mapa del mundo, no en el minimapa, clic y
  Mayús+clic, el interruptor) y el ratón al final.
- Viejas, en `dist157-plano` (con lo de todos los equipos): `prueba_143_mapa`, `prueba_145_mapa`, `prueba_146_mapa_botin`,
  `prueba_149_d_mazmorras`, `prueba_139_modulos`, `prueba_139_interfaz`, `prueba_139_revision`, `prueba_139_flecha`,
  `prueba_139_misiones2`, `prueba_137_anuncios`, `prueba_140_mundo`, `prueba_150_mazmorra_nivel`, `prueba_156_mapa`:
  **0 errores**. `prueba_letras`: 28 combinaciones, 0 descentrados. `prueba_botones` con `BANCO_PAGINAS=mazmorras`: 50
  probados, 0 con error, 0 sin efecto.
- Con HEAD + SOLO lo mío (aislado): `prueba_147_mazmorras_combate`, `prueba_148_d_mazmorras`, `prueba_150_datos_mazmorras`,
  `prueba_156_forever` y `prueba_140_dia` **pasan**; en el build con todos fallan por trabajo de otros equipos (ver «Para el
  coordinador»).
- Tres pruebas viejas cambiadas a propósito (lo pidió el análisis): `prueba_139_modulos` (H9: «¿Por qué aproximado?»
  solo con algo aproximado; H1: «Alfa aún no tiene el plano…»), `prueba_148_d_mazmorras` U54 («Ver sus jefes»),
  `prueba_149_d_mazmorras` U55 (H9).
- Herramientas: `sin_polestar` 0, `parecido --revisar` 0, `trampas` 0 nuevas, `latidos` 0, `restringidas` 0 sin revisar,
  `texturas` 0, `texturas_alfa --revisar` 148/148, `legal` 0, `globales` 0, `revisar` sin errores, `textos aldia` al día.
- `tools/fabrica.py` (sin `--aceptar`): 1 ruta nueva, `mazmorras.brujulaVuelta = true` (mía). Las 3 FALLA de
  `bolsas.*` / `qol.bagsLow` son del equipo 6.

## Capturas (`tools/banco/shot-157-*.png`, de `prueba_157_plano.lua`)
- `shot-157-plano-minas.png`: las Minas al entrar. Pestañas «Abajo / Arriba» (está en «Arriba», donde va el 1.º), la
  entrada con su reja y el camino punteado de la entrada al 1.º (resaltado en verde) y de ahí al 3, 4, 6, 5 y 7 (el
  final, dorado); los de «Abajo» tenues. Abajo: «Tu lugar en el plano es aproximado. Desde la entrada, el siguiente jefe
  queda al sur. Vas camino al primer jefe.», «¿Por qué aproximado?», la leyenda en dos renglones y el camino de 7 medallas.
- `shot-157-plano-minas-uno.png`: tras vencer al 1.º y al 2.º: pestaña «Abajo», el 1 apagado con palomita, la huella
  «Vas por aquí (aprox.)» entre el 1 y el 3, el 3 resaltado; «…queda al este. Hay que bajar. Vas entre el jefe 2 y el 3».
- `shot-157-brujula-minas-uno.png` / `-vuelta.png` / `-rastreador.png`: la brújula con el aro y la flecha ámbar
  (aproximada), «Jefe 3 · 2 de 7», el rumbo con «Hay que bajar.» y la línea «Llevas 18:32 · récord 13:09 · misiones 1 de 3»
  (dos renglones, dentro de la placa).
- `shot-157-brujula-salon.png`: el Salón sin plano: medalla «1» en lugar del aro, «0 de 4», «Alfa aún no conoce a los que
  faltan: los aprende al pelear con ellos.»
- `shot-157-plano-salon.png`: la ventana sin plano: lobo atento, «Alfa aún no tiene el plano de esta mazmorra», «Todavía
  no sabe dónde está cada jefe: lo aprende al pelear con ellos.» y «Ver sus jefes».
- `shot-157-plano-salon-aprendido.png`: el Salón con la sonda (posición simulada): la entrada, el 1 vencido, el 2
  resaltado, tu flecha verde entre ellos, «Centrar en mí», «Piso: Arriba.».
- `shot-157-escritorio-plano.png`: el panel del Escritorio con el plano de las Minas y «Abrir el mapa».
(En el banco los jefes salen con «?»: sus nombres los da el juego.)

## Lo que no se pudo / quedó
- **H8 (paredes)**: 1.5.8, como se decidió. El plano dice «sin paredes» en su leyenda: las rectas pueden cruzar muros.
- 26 de 226 jefes clásicos no tienen lugar (Minas 6/7, Cumbre 11/14…): salen solo en el camino de abajo y la brújula dice
  «sigue el orden» con ellos.
- Las 4 de Forever: plano solo si el juego da tu posición dentro (H7, por confirmar) o, en otra versión, con la red de
  «Alfa aprende» para compartir los lugares aprendidos.
- Las salas de la manada (`SalasManada.lua`) no comparten nada de un plano de Alfa (necesitan posición; quedan como estaban).
- El camino de jefes de abajo (`V.DatosMapa`) es de `Vista.lua` (equipo 3): sigue a la vuelta por su contrato.

## Para el coordinador
1. **Ajuste en la página (equipo 3, `src/Alfa_Mazmorras/Ajustes.lua`, ~81, después de «Brújula dentro de la mazmorra»):**
   `{ kind = "toggle", key = ID .. ".brujulaVuelta", label = L["La vuelta en la brújula"], tooltip = L["Debajo del siguiente jefe: cuánto llevas, tu récord y tus misiones de la mazmorra."], search = "compass, run, timer, record, quests, brujula, vuelta" },`
   (con su inglés: «The run on the compass» / «Under the next boss: your time, your record and your quests in the dungeon.»).
   Mientras no esté, el valor de fábrica (`true`, en Brujula.lua) manda.
2. `fabrica.py --aceptar` para `mazmorras.brujulaVuelta` cuando cierren (las FALLA de bolsas son del equipo 6).
3. **«Centrar en mí»** usa `ic-personaje` porque el equipo 8 cambió así el del mapa del mundo (`Alfa_Mundo/Ventana.lua`) y
   `prueba_147` U51 pide el mismo ícono. Si el equipo 8 lo devuelve a `ic-raros`, devolver el mío
   (`MapaDentro.lua`, `ui.centrar`).
4. En el build con todos, fallaban por trabajo de otros (con HEAD + lo mío pasan): `prueba_147` O56 (la tarjeta en vivo y
   la ráfaga de QUEST_LOG_UPDATE, EnVivo del equipo 3), `prueba_150_datos_mazmorras` (jefe de Forever aprendido),
   `prueba_156_forever` (18) y `prueba_140_dia` (33); `prueba_148` C45 ya lo arregló el equipo 3.
   **`prueba.py` completo con `ALFA_DIST=dist157-plano`: «con problemas», nada mío**: `prueba_128_lya` (fin de mazmorra:
   pasa con HEAD + lo mío), notas de la 1.5.7 (`Novedades.lua`/`LoNuevo.lua`, del coordinador), `prueba_150_carga_entrada`
   (772 ms con HEAD solo, 814 ms con HEAD + lo mío: el tope es 734 y la máquina estaba cargada con las pruebas de todos),
   un camino de 17 ms en `prueba_149_viaje` (navegación), la Enciclopedia en 65 cuadros (memoria), la XP con secretos
   (`Alfa_Nucleo/Experiencia.lua:135/185`, bolsas) y su escenario 5 de `serie150` (secretos en una mazmorra: el mismo error).
5. `tools/banco/shot-157-mapa-*.png` (las del análisis) se pisaron un rato al correr `analisis157_mapa_forever.lua` con mi
   build; ya las rehíce con HEAD (las de «antes»). Mis capturas son `shot-157-plano-*`, `shot-157-brujula-*` y
   `shot-157-escritorio-plano` (todas en `.gitignore`).
6. `docs/MAPA.md` (síntoma → dónde mirar): «la M abre una caja vacía / no sale el plano» → `MapaDentro.lua` (`Md.HayPlano`,
   `Md.PlanoPropio`); «la brújula dice que ya cayeron todos» → `Brujula.lua` (`Bj.Cuenta`, `Bj.Leer`); «no salen las
   entradas en el mapa» → `Capa.lua` (`maps.dungeons`).

## Para revisar en el juego
1. En las Minas de la Muerte (o cualquier clásica), la M: el plano de Alfa con los jefes numerados, la entrada, el
   siguiente resaltado y los niveles «Abajo / Arriba»; pasa el ratón por un jefe (su consejo) y dale clic (su botín).
2. En una de Forever sin aprender (el Salón de los Señores Feudales): la M abre el mapa del juego, la tarjeta de entrada
   no ofrece «Ver el mapa» y la brújula nunca dice «¡Ya cayeron todos!».
3. `/alfa confirmar` → «¿Alfa sabe dónde estás dentro de una mazmorra?»: camina un poco dentro y abre el mapa. Avisa si
   sale tu flecha (el juego da tu posición) o «Vas por aquí (aprox.)» (no la da).
4. La brújula en una vuelta: «Llevas · récord · misiones»; el globo con sus jefes y tus misiones; en combate no toma clics.
5. El mapa del mundo con «Entradas de mazmorras»: cada entrada con su rango; Mayús+clic pone la flecha.
6. En las Cuevas de los Lamentos tras vencer a un jefe: «Hay que subir/bajar» bien (no al revés).

## CHANGELOG

**Español**
- **El mapa de la mazmorra, dibujado por Alfa.** WoW Forever no trae planos de sus mazmorras, así que Alfa dibuja el suyo
  en las 26 clásicas: sus jefes numerados en su lugar, el camino entre ellos, la entrada, el siguiente resaltado, los
  vencidos con su palomita y, si tiene partes arriba y abajo, sus niveles. Pasa el ratón por un jefe para su consejo y
  dale clic para ver lo que suelta.
- **La brújula ya no inventa.** Nunca más «¡Ya cayeron todos los jefes!» al entrar a una mazmorra nueva: si Alfa aún no
  conoce a sus jefes, te lo dice y cuenta los que llevas. Si no sabe hacia dónde, te enseña el número del siguiente jefe;
  y si sabe, apunta y te dice si hay que subir o bajar.
- **Tu vuelta en la brújula**: cuánto llevas, tu récord y tus misiones de ahí, en una línea; al pasar el ratón, sus jefes
  (los que ya cayeron y en qué intento) y tus misiones.
- **Nada promete un mapa que no hay**: en una mazmorra sin plano, la M abre el mapa del juego y la tarjeta de entrada te
  ofrece ver sus jefes.
- **Las entradas de mazmorras vuelven al mapa del mundo**, con su rango de niveles. Mayús+clic y la flecha te lleva.
- Alfa revisa si el juego dice dónde estás dentro de una mazmorra (`/alfa confirmar`); si lo dice, el plano marca dónde
  estás y Alfa aprende el de las mazmorras de Forever.

**English**
- **The dungeon map, drawn by Alfa.** WoW Forever doesn't ship maps for its dungeons, so Alfa draws its own for the 26
  classic ones: the bosses numbered in their spots, the path between them, the entrance, the next one highlighted, the
  defeated ones checked off and, when the dungeon has upper and lower parts, its levels. Hover a boss for its tip and
  click it to see what it drops.
- **The compass no longer makes things up.** No more "All bosses are down!" when you walk into a new dungeon: if Alfa
  doesn't know its bosses yet, it says so and counts the ones you've beaten. When it can't tell the way, it shows the next
  boss's number; when it can, it points there and tells you whether to go up or down.
- **Your run on the compass**: your time, your record and your quests there, in one line; hover it for its bosses (the
  ones down and on which attempt) and your quests.
- **Nothing promises a map that isn't there**: in a dungeon without one, M opens the game's map and the entry card offers
  its bosses instead.
- **Dungeon entrances are back on the world map**, with their level range. Shift+click and the arrow takes you there.
- Alfa checks whether the game shares your position inside a dungeon (`/alfa confirmar`); if it does, the map shows where
  you are and Alfa learns the map of the Forever dungeons.
