# 1.5.7 — Análisis del mapa de mazmorras (área «mapa»)

Escenas: `tools/banco/analisis157_mapa_forever.lua` (lo que de verdad da Forever) y
`tools/banco/analisis157_mapa_plano.lua` (lo que cuesta el plano cuando hay uno). Armado en `dist157-mapa`:

```
ALFA_DIST=dist157-mapa python -I tools/build.py
ALFA_DIST=dist157-mapa .venv/Scripts/python -I tools/escena.py analisis157_mapa_forever.lua analisis157_mapa_plano.lua
```

Las tablas del juego se leyeron del cliente instalado (1.60.1.71139) con `tools/casc.py` (`leer_wdc5`); sus
FileDataID, por si alguien las necesita: UiMap 1957206, UiMapGroupMember 1957204, UiMapAssignment 1957219,
UiMapLink 2030690, UiMapArt 1957202, UiMapArtTile 1957210, UiMapXMapArt 1957217, JournalInstance 1237438,
JournalEncounter 1240336, DungeonEncounter 1347279.

## 1. Resumen

1. **El juego de Forever no trae ningún plano de mazmorra.** UiMap tiene 60 mapas y **0** de tipo mazmorra; sin pisos (UiMapGroupMember: 0 filas), sin pasos entre pisos (UiMapLink: 0), sin diario (JournalEncounter: 0) y ningún mapa de instancia en UiMapAssignment. Lo confirma la medición en el juego de Toxic (`tools/mapas.json`: 59 mapas, ninguno de tipo 4) y su cuenta: 0 jefes, 0 salas y 0 entradas aprendidas por dentro.
2. Por eso todo lo que se construyó sobre el plano entre la 1.3.9 y la 1.5.6 (pines, camino, pisos, «estás aquí», el botín al tocar un jefe, las salas de la manada) **nunca se ve en el juego**. Con la M, el jugador abre una caja vacía: «El juego no trae el plano de esta mazmorra». La brújula nunca apunta.
3. **Alfa sí tiene con qué dibujar su propio plano:** 200 de los 226 jefes clásicos (88 %) tienen su lugar y su altura en `Alfa_Datos/Pnj.lua`, y las 26 mazmorras clásicas tienen la entrada por dentro en VMaNGOS (`areatrigger_teleport`). 11 mazmorras tienen a todos sus jefes ubicados.
4. Hay dos errores visibles con datos del juego: en una mazmorra de Forever recién visitada, la brújula y el mapa dicen **«¡Ya cayeron todos los jefes!»** (con la cuenta de Toxic, «0 de 4»). Además, el juego usa **otros números de encuentro**: Alfa comparte 143 de 229 con el juego, y 10 mazmorras no comparten ninguno. En el banco eso mete **jefes fantasma** al camino («4 de 9» en las Minas).
5. Desde la 1.5.0 las **entradas de mazmorras ya no salen en el mapa del mundo**: la capa está prendida, pero tiene 0 pines. Solo quedan en el minimapa (25).

## 2. Hallazgos, de lo que más se nota a lo que menos

### H1 · El mapa de la mazmorra es una caja vacía en el juego, y la M la abre de fábrica
- **Qué ve hoy el jugador.** Entra a las Minas y aprieta M: se abre la ventana de 720×600 «Las Minas de la Muerte · *El plano por dentro, con tu avance*». Tres cuartas partes son un recuadro vacío con el lobo y el texto «El juego no trae el plano de esta mazmorra», más «Ver su camino», que lleva a otra ventana. Abajo hay una línea de estado y 7 medallas con «?». El mapa del juego solo sale con Alt+M, y eso no lo dice la ventana. A esta misma caja llevan «Ver el mapa» de la tarjeta «Entraste a…», «Mapa por dentro» de la página, el botón «Mapa de Alfa de esta mazmorra» del mapa del juego, el clic en la brújula, la pregunta de Lya «¿Cómo sé dónde estoy dentro de una mazmorra?» (cuya respuesta promete «acercas con la rueda, cambias de piso») y el panel del Escritorio.
- **Evidencia.**
  - Tablas del cliente instalado: UiMap 60 filas con tipos {1: 1, 2: 4, 3: 51, 6: 4}, ninguna de tipo 4 ni 5; UiMapGroupMember, UiMapLink, JournalInstance y JournalEncounter con 0 registros; UiMapAssignment solo cubre los mapas 0, 1, 30, 489, 529, 2991 y 2997, y ninguna instancia.
  - `tools/mapas.json` (medido en el juego con `/alfa mapas`, que recorre los uiMapID del 1 al 4165): 59 marcos, ninguno de tipo 4.
  - Variables guardadas de Toxic: `AlfaNucleoDB.mazmorras` solo tiene `horas` y `entradas` por clave. No hay `jefesPlano`, `salas`, entradas por número de mapa ni `aprendidas`, aunque hizo el Salón, Brazanegra, el Sitio de Excavación y las Cuevas (`AlfaNucleoCharDB.mazmorras.jefes`).
  - Escena `analisis157_mapa_forever.lua`: `Md.Leer` da `mapa nil, pisos 0, arte false`; «de 30 mazmorras: 0 con plano»; `D.PlanoDe` es nil (las tarjetas de la lista tampoco tienen arte). La M queda en `AlfaMazmorraMapaTecla` y Alt+M en el mapa del juego (`mapaConM` prendido de fábrica). El botón del mapa del juego se ve (`MapaDentro.lua:785-790` solo revisa que estés en una mazmorra). `Md.OfrecerPrimeraVez` da false (sí revisa el plano).
  - Captura: `shot-157-mapa-minas-entrada.png` (se rehace con `BANCO_CAPTURAS=<carpeta>`).
- **Propuesta (corta, mientras no haya plano propio).** Que nada prometa un plano que no existe. Una función `Md.HayPlano(s)` (plano del juego o plano propio, ver H2) y:
  - `Brujula.lua:784-810` (`Bj.Teclas`): tomar la M solo si `HayPlano`.
  - `MapaDentro.lua:785-790` (`RevisarBotonMapa`): el botón del mapa del juego, solo con plano.
  - `Vista.lua:522` y `Vista.lua:1401`: «Mapa por dentro» y «Ver el mapa», solo con plano. Sin plano se queda «Ver sus jefes».
  - `Alfa_Lya/Guia.lua:160-164` (`existe`) y `EscritorioPaneles.lua:1499-1520`: lo mismo.
  - El subtítulo de la ventana (`MapaDentro.lua:573`), según haya plano o no.
- **Cómo se nota.** La M vuelve a abrir el mapa del juego dentro de la mazmorra, y ningún botón lleva a una caja vacía.
- **Esfuerzo:** S. **Riesgo:** bajo. Es una condición más en cada entrada y la prueba `prueba_145_mapa` sigue sirviendo, porque ahí sí hay plano simulado.

### H2 · Alfa puede dibujar su propio plano con sus datos (lo que más se notaría)
- **Qué ve hoy el jugador.** Los jefes no tienen lugar en ningún mapa. Solo aparecen como medallas en fila.
- **Evidencia** (conteo sobre `src/Alfa_Datos` y `fuentes/vmangos/mundo.sqlite`):

  | Dato propio | Cobertura |
  |---|---|
  | Jefes clásicos con lugar (x, y) en su instancia | **200 de 226 (88,5 %)**, todos con altura (z) |
  | Mazmorras con **todos** sus jefes ubicados | **11 de 30**: Colmillo Oscuro 8/8, Mazmorras de Ventormenta 5/5, Horado 6/6, Brazanegra 7/7, Uldaman 7/7, Monasterio 7/7, Onyxia 1/1, Maraudon 8/8, Sima Ígnea 4/4, La Masacre 16/16 y Ruinas de Ahn'Qiraj 6/6 |
  | Con casi todos | 15: Minas 6/7, Cuevas 7/8, Gnomeregan 4/5, Templo 7/8, Zahúrda 3/4, Zul'Farrak 5/8, Cumbre 11/14, Profundidades 17/19, Scholomance 11/13, Zul'Gurub 8/10, Stratholme 10/13, Núcleo 8/10, Alanegra 7/8, Templo de AQ 8/9 y Naxxramas 13/15 |
  | Entrada por dentro (`areatrigger_teleport`, x, y, z) | **26 de 26** clásicas |
  | Las 4 de Forever | 0: sin lugares en las bases |
  | Niveles por altura (saltos de más de 15 yd entre jefes) | de 1 a 6 según la mazmorra: Colmillo 4, Cuevas 3, Gnomeregan 3, Cumbre 4, Maraudon 5, Templo de AQ 6… |

  El código del plano ya existe y funciona en el banco con un plano simulado (`prueba_145_mapa`, `analisis157_mapa_plano`): calaveras numeradas, el siguiente resaltado, los vencidos atenuados con palomita, la entrada, el camino punteado, «Vas por aquí (aprox.)» entre el último jefe vencido y el siguiente, el consejo al pasar el ratón y el botín con el jefe en 3D al hacer clic (`PinJefe.lua`). Solo le falta un plano.
- **Propuesta: «plano esquemático propio».**
  1. `tools/datos.py`: para cada mazmorra, en su línea de `mazmorras`, un bloque con la entrada por dentro (x, y, z), el recuadro de los lugares y, por cada jefe, su nivel de altura y su posición en 0-1, ya calculados. No hace falta ninguna llamada a `C_Map` en el juego.
  2. `DatosPropios.lua`: `AD.PlanoMazmorra(mapa)`.
  3. `MapaDentro.lua`: si `s.arte` es nil y hay plano propio, el mismo lienzo con un fondo propio (un `K.Caja` hundido y una rejilla tenue, sin arte del juego) y la proporción del recuadro. Los «pisos» del selector salen de los niveles de altura («Arriba», «Abajo» o «Nivel 1…N»).
  4. `Brujula.lua` (`armarPines`): una cuarta fuente, «datos», después de la del juego y de lo aprendido. La entrada sale de los datos antes que de `Bj.Entrada`.
  5. «Sube» o «Baja» comparando la altura del último jefe vencido con la del siguiente (hoy `Bj.HaciaPiso` depende de `relativeHeightIndex`, que el juego no da).
- **Cómo se nota.** En las 26 clásicas, la M abre un mapa de verdad: los jefes numerados en su lugar, la entrada, el orden, lo vencido, el siguiente, por qué lado queda y, con un clic, lo que suelta cada jefe. Vuelve a funcionar todo lo de la 1.3.9 a la 1.4.6 que hoy no corre.
- **Esfuerzo:** M (datos.py, una función de datos y la variante sin arte del lienzo). **Riesgo:** medio. Sin paredes, las líneas van en recta y pueden cruzar muros; debe decir «el orden, no el camino». En las mazmorras de varios niveles, dos jefes encimados en x, y se separan por altura.

### H3 · La brújula nunca apunta y dice «¡Ya cayeron todos los jefes!» al entrar a una de Forever
- **Qué ve hoy el jugador.**
  - En las Minas: la placa arriba a la derecha dice «Jefe 1 · 0 de 7 / El juego no marca a este jefe en el plano: sigue el camino de jefes.», con la rosa N/O/S/E vacía y sin flecha, siempre.
  - En el Salón de los Señores Feudales con una cuenta nueva: «Brújula de la mazmorra / **¡Ya cayeron todos los jefes!**», y el mapa dice lo mismo.
  - Con una cuenta como la de Toxic (la entrada guardada dice 4 jefes y no hay ninguno aprendido): «**0 de 4 — ¡Ya cayeron todos los jefes!**».
- **Evidencia.**
  - Escena: `flecha: false` en todos los pasos.
  - `Brujula.lua:480-483`: sin siguiente jefe (`V.SiguienteJefe` da nil cuando `D.Jefes` está vacío) se pone ese texto aunque `D.Cuenta` dé total 0 o 4.
  - Capturas: `shot-157-mapa-brujula-minas.png` y `shot-157-mapa-brujula-salon.png`.
- **Propuesta.**
  - `Bj.Leer`: si el total es 0 o no hay jefes conocidos, decir «Alfa aprende sus jefes al pelear con ellos» (con H6 serían «4 jefes; aún no los conoces»). «¡Ya cayeron todos!» solo cuando de verdad `vencidos >= total > 0`.
  - `Bj.Pintar`: sin dirección, esconder el aro y poner en su lugar la medalla con el número del siguiente jefe. Una brújula que nunca apunta confunde.
  - Con H2, la flecha apunta en el plano (norte arriba) desde el último jefe vencido, o desde la entrada, hacia el siguiente. `Bj.Rumbo` ya lo hace con `fuente = "camino"`/`"entrada"`.
- **Cómo se nota.** La brújula dice algo cierto desde que entras y, con plano propio, apunta.
- **Esfuerzo:** S (texto y aro); la flecha llega con H2. **Riesgo:** bajo.

### H4 · El juego usa otros números de encuentro: aparecen jefes fantasma y no se marca el jefe vencido
*(Esto toca sobre todo al seguimiento, pero el jugador lo ve en el camino de jefes del mapa y en la brújula.)*
- **Qué ve el jugador.** En el banco, al vencer a los jefes de las Minas con los números que da Forever, el camino de abajo crece con medallas «?✓» de jefes que no existen, la cuenta pasa a «4 de 9 vencidos» (son 7 jefes) y el jefe que de verdad cayó no se marca. Pasa incluso cuando `boss1` trae el PNJ correcto: `jefesNpc[2744] = 646`, pero el sistema creó otro jefe aprendido `e2744` con PNJ 646, duplicado del 4.º.
- **Evidencia.**
  - `DungeonEncounter.db2` del cliente comparado con `Alfa_Datos/Mazmorras.lua`: Alfa comparte **143 de 229** encuentros con el juego.
  - Sin ninguno en común (10 mazmorras): Colmillo (464-471 contra 2748-2755), Mazmorras de Ventormenta, Minas (161-167 contra 2741-2747 más 3676), Horado, Brazanegra, Gnomeregan, Zahúrda, Scholomance, Sima Ígnea y Naxxramas. Onyxia tampoco coincide (707 contra 1084).
  - Con algunos distintos: Cumbre 5, Templo 1, Monasterio 1 y Profundidades 1.
  - Escena, paso «vences a los dos primeros» y siguiente: «con los números de Forever y sin nombre: 2 de 9» y «2744 … el 4.º marcado: false», con la lista de `D.Jefes` impresa (jefes 8-11 `aprendido=true`).
  - Causa: `Aprender.lua` (`Fa.AlEmpezar`/`aprender`) y `Datos.lua:1783-1787` aprenden un jefe nuevo también en una mazmorra que ya tiene datos.
- **Propuesta.**
  - (a) Durante el juego: en una mazmorra con datos, si el PNJ de `boss1..5` o `jefesNpc` coincide con un jefe conocido, se anota que ese encuentro es ese jefe y no se crea un jefe nuevo. `D.Jefes` quita duplicados por PNJ. Archivos: `Aprender.lua` y `Datos.lua` (`alVencer`, `jefePorEncuentro`, `D.AprenderJefe`).
  - (b) Al armar: `tools/datos.py` lee `DungeonEncounter` con casc y empareja por orden (`OrderIndex`) cuando las cuentas coinciden (Colmillo 8/8, Mazmorras de Ventormenta 5/5, Horado 6/6, Sima 4/4, Naxxramas 15/15, Onyxia 1/1). Así `AD.JefeDeEncuentro(2741)` responde.
  - Una prueba que falle primero: la escena ya lo reproduce. Copiarla a `prueba_157_*`.
- **Cómo se nota.** Al vencer a un jefe se marca el jefe correcto, el mapa y la brújula dicen «2 de 7» y no aparecen jefes que no existen.
- **Esfuerzo:** S-M. **Riesgo:** medio, porque toca el progreso guardado. Si alguien ya tiene fantasmas, conviene una migración que los junte.

### H5 · Las entradas de mazmorras desaparecieron del mapa del mundo en la 1.5.0
- **Qué ve hoy el jugador.** En Ajustes del mapa, «Entradas de mazmorras» está prendida y su ayuda promete «Cada entrada de mazmorra y banda con su rango de niveles. Clic: su página; Mayús+clic: la flecha te lleva.». Ni en el mapa del juego ni en el de Alfa sale ninguna. Solo aparecen en el minimapa.
- **Evidencia.**
  - Escena, paso «afuera»: `maps.dungeonPins = true`, la capa «maps.dungeons» tiene **0 pines** y ni siquiera está entre las capas de `N.Pines`; «mazmorras.entradas» tiene **25** y es solo del minimapa.
  - `Capa.lua:100` pasa `{ mundo = false, minimapa = true }`, y su comentario (`Capa.lua:3-6`) supone que «el motor ya las marca en el mapa del mundo». Ese archivo (`Maps/Dungeons.lua`) se retiró en la 1.5.0 (`docs/notas-1.5.0/oleada3-b4.md:58`).
  - `Alfa_Mundo/Marcas.lua:41` lee «maps.dungeons», pero nadie lo publica. La ayuda está en `Alfa_Mundo/Capas.lua:452`.
  - De las 30, faltan las 4 de Forever (para una cuenta nueva `D.Entrada` da nil y «Llévame a la entrada» no puede) y Alanegra.
- **Propuesta.** En `Capa.lua`, publicar también «maps.dungeons» (mundo = true, con `maps.dungeonPins` como interruptor): los mismos pines, con su rango de niveles, en verde las hechas y con la cuenta de jefes en el globo. Clic abre la página y Mayús+clic lleva la flecha (`D.GuiarEntrada`). Para las de Forever: compartir la entrada aprendida (`D.AprenderEntrada`) por la red de «Alfa aprende» (`1g`, dos lobos) y llevarla a `tools/aprende.py` y luego a `datos.py`. Así el paquete trae las cuatro, sacadas del juego.
- **Cómo se nota.** Abres el mapa, ves dónde queda cada mazmorra, con su nivel, y con un Mayús+clic la flecha te lleva.
- **Esfuerzo:** S (pines) + S-M (Forever por la red). **Riesgo:** bajo. Revisar el tope de pines de `N.Pines` (1.5.6, B3).

### H6 · Las mazmorras de Forever no tienen lista de jefes hasta pelear, aunque el juego la trae
- **Qué ve el jugador.** Primera vez en el Salón, las Ruinas, el Sitio de Excavación o Dalaran: ninguna medalla abajo, la tarjeta dice «Alfa aprende sus jefes al pelear con ellos» y la brújula dice H3.
- **Evidencia.** `DungeonEncounter.db2` trae sus encuentros en orden: Dalaran 9 (3298-3303, 3310-3312), Sitio de Excavación 4 (3480, 3481, 3644, 3482), Ruinas 7 (3353, 3357, 3355, 3408, 3411, 3412, 3354) y Salón 4 (3493, 3495, 3494, 3496). Coincide con lo que Toxic tiene vencido (`e3495` en el Salón) y con las cuentas guardadas de antes (`entradas[...].jefes`: 9, 4, 7, 4). Escena: «jefes conocidos: 0, cuenta: 0 0».
- **Propuesta.** `tools/datos.py`: la línea de `mazmorras` de 2959, 2998, 2999 y 3065 con `orden:encuentro:0`, sacada del juego instalado (solo números; los nombres llegan del juego al pelear, en tu idioma). `D.Jefes` ya acepta jefes sin PNJ.
- **Cómo se nota.** Desde la primera visita: «4 jefes · Jefe 1 → Jefe 4», el siguiente marcado y el final sabido.
- **Esfuerzo:** S. **Riesgo:** bajo. Va junto con H4(b), que toca el mismo archivo.

### H7 · No se sabe si Forever da tu posición dentro de la instancia, y de eso depende «estás aquí» y ver al grupo
- **Qué ve el jugador.** Sin plano, nada. Con el plano propio de H2, el lugar sería aproximado («Vas por aquí (aprox.)» entre jefes) mientras no se sepa más.
- **Evidencia.**
  - `motor/Alfa/Base/Cliente.lua` (`mundoPorUnidad`) no le pregunta a `UnitPosition` dentro de instancias, a propósito. La documentación del juego (`UnitDocumentation.lua:2714`) no marca `UnitPosition` como secreta ni restringida.
  - En la cuenta de Toxic no se aprendió ninguna sala ni entrada con posición. Es coherente con que no haya plano, pero no prueba que el juego no la dé.
- **Propuesta.** Una sonda chica en `Brujula.lua` o `Aprender.lua`: al entrar y en cada `ENCOUNTER_START`, fuera de combate y con `pcall` y revisión de secretos, anotar una vez por mazmorra si `UnitPosition("player")` trae el mapa de la instancia y números, y si `GetPlayerFacing()` responde (en `AlfaNucleoDB.mazmorras.sonda`). Agregar un punto en `/alfa confirmar` («¿Alfa sabe dónde estás dentro?»). Si la da: «Estás aquí» exacto en el plano propio (mundo a plano con el mismo recuadro de H2), flecha de verdad en la brújula y el grupo en el plano (`UnitPosition("partyN")`, como ya hace `Reiniciar.lua:58-61`).
- **Cómo se nota.** Si el juego la da, el mapa propio pasa de «aprox.» a «estás aquí» y la brújula gira contigo. Si no, Alfa lo sabe y deja de intentar.
- **Esfuerzo:** S. **Riesgo:** bajo (solo lee).

### H8 · El plano con paredes se puede sacar del juego instalado, como Senderos
- **Qué se ganaría.** El «mapa de Zelda» que pidió Toxic: la silueta de por dónde se camina en cada nivel, con el camino real entre jefes en vez de rectas.
- **Evidencia.**
  - WDT de cada instancia, leído con casc: las Minas tienen 36 pedazos de terreno (ADT) y Colmillo 25; las cuatro de Forever también son de terreno: Dalaran 25, Sitio de Excavación 39, Ruinas 9 y Salón 81. El proceso de Senderos (`tools/senderos.py extraer|unir|empacar`) ya maneja terreno, WMO y M2 dentro de cada pedazo, como en Zephras (2991).
  - Las Cuevas, la Sima Ígnea y Brazanegra son un solo WMO global (MODF en el WDT): eso pide soporte nuevo en `senderos_terreno.pedazos`.
- **Propuesta.** `tools/senderos.py` acepta mapas de instancia. Un `tools/planos.py` saca de las celdas una TGA por nivel de altura (la silueta en blanco que tiñe el Kit), dentro de un paquete `Alfa_Mazmorras_Planos` que se carga a pedido. El camino entre jefes usa el A* de Senderos.
- **Cómo se nota.** El plano deja de ser un esquema y se ve la forma de la mazmorra, sus niveles y el camino.
- **Esfuerzo:** L. **Riesgo:** alto (tiempo de extracción, tamaño y niveles encimados). **Legal:** es un dato derivado del terreno, igual que Senderos, no arte del juego; aun así, anotarlo en `docs/LEGAL.md` antes de publicarlo. Conviene hacerlo después de H2: con H2 ya se ve un mapa en la 1.5.7, y H8 puede quedar para la 1.5.8.

### H9 · Detalles del plano que conviene arreglar antes de reutilizarlo (H2)
- **Lo que se ve en el banco** (`shot-145-mapa-entrada.png`, `shot-143-mapa-jefes.png`):
  - La leyenda dice «Calavera: un jefe», pero el ícono es la **mira** `ic-raros` (`MapaDentro.lua:319`), el mismo de «Centrar en mí» (`MapaDentro.lua:722`). No hay calavera en `motor/Alfa/Media/UI`.
  - Colores sin explicar: el siguiente va en verde (acento), los pendientes en **rojo** (peligro, se lee como «peligro») y el final en dorado.
  - En modo historia (prendido de fábrica) la medalla dice «?» y el nombre «Jefe 3» (`Piezas.lua:749`): el número se esconde donde más sirve.
  - «¿Por qué aproximado?» sale aunque no haya nada aproximado en el plano (`MapaDentro.lua:619-625`: `porque` se pone también cuando `d` es nil).
  - Al arrastrar se recoloca todo en cada cuadro: `Colocar` llama a `PonerJefes`, que cuesta **16,7 KB y 0,32 ms** por llamada. En total son **21 KB y 0,52 ms por cuadro**, unos 1,3 MB por segundo de arrastre a 60 cuadros.
- **Propuesta.**
  - Un ícono propio `ic-jefe` (calavera) en `tools/texturas_alfa.py`.
  - Pendientes en color neutro (`texto`) y una leyenda con «verde: el siguiente».
  - El número siempre en la medalla; el nombre en modo historia como «?».
  - «¿Por qué aproximado?» solo cuando `d` existe.
  - Al arrastrar, mover solo el lienzo (pines, camino y marcas son sus hijos) y recolocar solo al acercar o alejar.
- **Esfuerzo:** S. **Riesgo:** bajo.

### H10 · Rendimiento: hoy casi nada; con plano y posición, poco
| Medida (banco con `BANCO_FIEL`, reloj fiel en lo de 60 s) | Valor |
|---|---|
| Abrir el mapa por primera vez (sin plano) | 4,0 ms y 713 KB (se crea la ventana) |
| `Md.Pintar` sin plano | 0,70 ms |
| `Bj.Pintar` sin plano | 0,10 ms |
| 60 s quieto dentro con el mapa abierto y la brújula (sin plano) | sin relojes propios (no hay posición): no cuesta más que la base. La base hace ruido: 6,2-8,5 MB por los otros módulos |
| Con plano y posición: 60 s caminando, mapa y brújula | **+0,67 MB/min y +20 ms/min** sobre la base (2,67 MB contra 2,00 MB) |
| … solo la brújula (repinta cada 2 s, gira cada 0,2 s) | +0,55 MB/min (30 repintes de 18 KB) |
| … solo el mapa (la flecha cada 0,25 s) | +0,11 MB/min |
| Cambiar de piso | 2,0 ms y 51 KB |
| Una vuelta de la rueda | 0,8 ms y 50 KB |
| Un cuadro de arrastre | 0,52 ms y 21 KB (ver H9) |
| `Bj.Pines` | 0 KB con la caché del cuadro; 6,9 KB al armarlos de nuevo |

No hay nada que urja. Lo único que se sentiría es el arrastre (H9). Si se reutiliza el lienzo para el plano propio, conviene arreglarlo primero.

### H11 · Unas 1 500 líneas no corren nunca en el juego, y la red de salas tampoco
- **Evidencia.**
  - Partes del código que necesitan el plano del juego:
    - `MapaDentro.lua:128-540` (el lienzo, los jefes aprendidos y la flecha)
    - `Brujula.lua:70-430` (pines, salas, entrada aprendida, enlaces y pisos)
    - `SalasManada.lua` (267 líneas; red `s`)
    - la ventanita de `PinJefe.lua` (~440 líneas: solo se abre desde un pin del plano)
  - El diagnóstico `Bj.RevisarJefesDelJuego` nunca avisó en el juego porque sale en cuanto `s.mapa` es nil. Por eso `/alfa errores` de Toxic no dice nada.
  - En la cuenta real: `salas`, `jefesPlano` y entradas por mapa están vacíos.
- **Propuesta.** No borrarlas: H2 las revive con el plano propio, en especial los pines, el camino, «Vas por aquí» y el botín al hacer clic. Las salas de la manada solo sirven con posición (H7): dejarlas apagadas como están y no construir nada nuevo encima del plano del juego.

## 3. Lo que está bien (para no tocarlo)
- **El camino de jefes de abajo** (`Pz.MapaJefes`) funciona sin plano: medallas, palomitas, el siguiente resaltado y el globo con «Vencido» o «Sigue». Hoy es lo único útil del mapa en el juego.
- **La tarjeta al entrar** es una sola, con jefes, «Te falta» y dos acciones («Entraste a Las Minas de la Muerte | 7 jefes, 0 vencidos. / Te falta: comida.»).
- **La M se devuelve al salir** (`Bj.RevisarTecla`): en la escena, fuera de la mazmorra la M es del juego.
- **Nada de ratón en combate** (`ratonPlano`, `ratonPlaca`). Todo pasa por `pcall` y revisa secretos. En combate no se carga nada.
- **Textos sin cortes:** el render de las 6 capturas da 0 CORTADO. La placa crece hasta 3 renglones (`K.Parrafo`) y el título se encaja (`K.Encajar`).
- **Llegar desde fuera a las clásicas:** `D.GuiarEntrada("deadmines")` pone la flecha en el Páramo de Poniente 38.0, 77.5 y el viaje termina al cruzar el portal.
- **El costo** sin plano es casi nulo, y con plano y posición es chico (H10).

## 4. Para repartir (archivos por propuesta)

| Propuesta | Archivos | Choca con |
|---|---|---|
| H1 · no prometer un plano que no hay | `Alfa_Mazmorras/MapaDentro.lua` (RevisarBotonMapa, subtítulo, `Md.HayPlano`), `Brujula.lua` (`Bj.Teclas`), `Vista.lua` (522, 1401), `Alfa_Lya/Guia.lua` (160-164), `Alfa_Bienvenida/EscritorioPaneles.lua` (1499-1520), `Textos.lua` | H2 (mismo `Md.HayPlano`): un solo equipo para H1, H2, H3 y H9 |
| H2 · plano esquemático propio | `tools/datos.py` (bloque `plano` en `mazmorras`), `Alfa_Nucleo/DatosPropios.lua` (`AD.PlanoMazmorra`), `Alfa_Mazmorras/MapaDentro.lua` (lienzo sin arte, niveles), `Brujula.lua` (fuente «datos», entrada, sube o baja por altura), `Textos.lua`, `textos/<loc>/Alfa_1.5.7*.json`, prueba nueva `prueba_157_mapa_propio.lua` | `tools/datos.py` también con H4(b), H5 y H6 |
| H3 · brújula honesta | `Alfa_Mazmorras/Brujula.lua` (`Bj.Leer` 480-495, `Bj.Pintar` 650-706) | mismo equipo que H1 y H2 |
| H4 · números de encuentro del juego | `Alfa_Mazmorras/Aprender.lua`, `Datos.lua` (`alVencer`, `jefePorEncuentro`, `D.AprenderJefe`, `D.Jefes`), `tools/datos.py` (leer `DungeonEncounter` con casc), quizá una migración que junte fantasmas | **equipo de seguimiento**; `datos.py` con H2, H5 y H6 |
| H5 · entradas en el mapa del mundo | `Alfa_Mazmorras/Capa.lua`, `Alfa_Mundo/Capas.lua` (ayuda), `Alfa_Mundo/Marcas.lua` (solo revisar), red de «Alfa aprende» (`Alfa_Mazmorras/Aprender.lua`, `Alfa_Manada/Aprende.lua`, `tools/aprende.py`) para las de Forever | `Aprender.lua` con H4 |
| H6 · lista de jefes de Forever | `tools/datos.py` (+ `tools/casc.py` TABLAS: agregar `DungeonEncounter` 1347279) | `datos.py` con H2 y H4 |
| H7 · sonda de posición | `Alfa_Mazmorras/Brujula.lua` o `Aprender.lua` (sonda), `N.Confirmar` en `Brujula.lua:859-874` | ninguno |
| H8 · silueta desde el juego | `tools/senderos*.py` (instancias, MODF global), `tools/planos.py` (nuevo), `src/Alfa_Mazmorras_Planos/` (nuevo), `docs/LEGAL.md` | Senderos (equipo de navegación) |
| H9 · detalles del lienzo | `MapaDentro.lua` (319, 356, 619-625, 734, `Colocar`), `Piezas.lua` (749-752), `tools/texturas_alfa.py` (`ic-jefe`) | mismo equipo que H2 |

Orden sugerido para la 1.5.7: **H1 + H3 + H6 + H4** (S, se nota al entrar), luego **H2 + H9** (el mapa de verdad), **H5** y **H7**. **H8**, para la 1.5.8.
