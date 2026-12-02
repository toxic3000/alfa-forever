# 1.5.6 — Análisis: combate, grupo y lo social

Área: Combate, Curación, Mazmorras, Talentos y equipo (Builds), La Jauría (Manada y su Red), Lya, Inicio/Hoy y la ficha.
Solo análisis. No toqué nada de `src/`, `motor/` ni de las herramientas.

**Cómo se midió.** Siete escenas nuevas en `tools/banco/analisis156_combate-social_*.lua`, armadas en
`dist156-combate-social`. Comparten `analisis156_combate-social_comun.lua`, que sobre `serie150_comun.lua` agrega:

- un **reloj fiel**: cada `C_Timer` espera sus segundos (el banco normal los corre todos al instante);
- los Momentos y la entrada en silencio como en el juego (`BANCO_MOMENTOS`, `BANCO_ENTRADA`);
- la cuenta de cada globo de Lya, anuncio, aviso y sonido, con su momento y su archivo.

También corrí `tools/perfil.py` y `tools/perfil.py --paginas` y leí el WTF de Toxic (solo cifras). Se corre así:
`ALFA_DIST=dist156-combate-social .venv/Scripts/python -I tools/escena.py analisis156_combate-social_<x>.lua`.

En todas las escenas: 0 errores de Lua y 0 bloqueos («Alfa se ha bloqueado...»).

Ya lo cubren los análisis de rendimiento y de experiencia, así que aquí solo agrego mi ángulo:
- el tirón de `alVencer` (rendimiento H6);
- la página Manada que se rehace sola (rendimiento H7);
- la primera hora de fábrica (experiencia H3).

---

## 1. Resumen

1. **Un tanque oye 17 sonidos por minuto de Combate.**
   - Son 9 «ping» del aviso de reacción (Revancha) y 8 alertas de banda del aviso para cortar.
   - Estas 8 suenan aunque tu corte esté en recarga toda la pelea, o sea, sin poder hacer nada.
   - Todo viene prendido de fábrica.
2. **Lya en «Acompáñame» repite el objetivo de cada misión.**
   - Así está toda cuenta de antes de la 1.5.0, por la migración 9, incluida la de Toxic.
   - Da 14 globos por hora, y 12 son «Hay que llevar el recado y hablar con quien te espera»: lo que ya dice el rastreador.
   - Con el aullido al entregar suman 30 sonidos por hora.
3. **Las mazmorras de Forever están vacías en Mazmorras.**
   - El Salón de los Señores Feudales, el Sitio de Excavación de Los Humedales, las Ruinas de Lordaeron y Dalaran tienen 0 jefes, 0 consejos y 0 botín en los datos de Alfa.
   - Según su WTF, **6 de las 9 vueltas de Toxic** fueron ahí.
   - Además, 15 de las 26 mazmorras clásicas (todas las de nivel 52 o más y las bandas) no tienen consejos.
4. **Los marcos de Curación ponen curas en los clics de los híbridos que hacen daño.**
   - Son de fábrica y reemplazan a los del juego.
   - Le pasa al paladín de reprensión, al druida feral, al chamán de mejora y al sacerdote de sombras.
   - El clic izquierdo cura y selecciona. El derecho lanza una segunda cura en vez de abrir el menú.
5. **Entrar a una mazmorra son 4 avisos en 20 s, y el consejo útil de cada jefe nunca sale.**
   - Al entrar: el anuncio, «Antes de X te falta», «Entraste a X» y Lya, con 2 sonidos.
   - El consejo de verdad (`AntesDelJefe.lua`) se descarta adentro. Sale uno genérico sin nombre, solo en «Acompáñame».
   - La Red, en cambio, está sana: 1,2 mensajes por minuto de fábrica, 1,9 compartiendo, y oír un mensaje cuesta 0,03 ms.

---

## 2. Hallazgos ordenados por impacto visible

### C1. Combate: un sonido cada 3,5 s en la pelea de un tanque, la mitad sin poder hacer nada

**Qué nota el jugador hoy:**
- Un guerrero tanque en grupo oye un «ping» cada vez que Revancha se puede usar, sin fin.
- Cada vez que el enemigo empieza a lanzar algo suena la alerta de banda (`RAID_WARNING`) y sale la tarjeta roja «¡Está lanzando!», aunque su Patada o su Golpe de escudo estén en recarga.
- Lo mismo con el Martillo de justicia del paladín (60 s de recarga), la Espiral de la muerte del brujo y el Azote del druida.

**Evidencia:** escena `analisis156_combate-social_pelea.lua`. Guerrero de nivel 40 en grupo de 5, 60 s de pelea contra 5 enemigos; Revancha se puede usar 5 s de cada 6 y el enemigo lanza algo cada 8 s.
- **17 sonidos en 60 s:**
  - `Reacciones.lua:200` ×9: suena siempre, sin mirar `M.TextoPuede`, que solo calla el texto tras 4 veces. `ESPERA = 1.5` (l.27).
  - `Combate.lua:257` (`M.Sonar("RAID_WARNING")` desde `Corte.lua:252`) ×8, con los cortes en recarga toda la pelea. `Co.Habilidad` (`Corte.lua:45-59`) devuelve `primero` aunque no se pueda usar, y el sonido (l.251) no mira si está listo.
- De fábrica: `avisosSonido`, `corteSonido` y `corteSonidoOculto` prendidos (`Combate.lua:64,76,78`). El oculto agrega un «ping» en instancias con lo que el juego esconde.

**Propuesta:**
1. Reacción: que suene solo las veces que sale el texto (las 4 primeras por habilidad), o solo con Ejecutar y lo que brilla. `ESPERA` a 6 s.
2. Corte: suena solo si el corte está listo o le falta menos que lo que le queda al lanzamiento. Si está en recarga o no se puede usar (otra actitud o forma), tarjeta gris «Tu corte vuelve en 8 s» y sin sonido. El ping oculto, apagado de fábrica. Pide migración si se quiere cambiar para quien ya lo tiene.

**Cómo se va a notar:** de 17 a unos 4-5 sonidos por minuto, y cada uno significa «hazlo ya».

**Esfuerzo:** S. **Riesgo:** bajo; `prueba_131_combate` y `prueba_142_combate` cubren el corte.

### C2. Lya en «Acompáñame»: 14 globos por hora, 12 repiten el objetivo de la misión, y 30 aullidos

**Qué nota el jugador hoy:**
- Quien tenía Alfa antes de la 1.5.0 y nunca eligió quedó en «Acompáñame» por la migración 9 (`Lya/Cerebro.lua:83-92`).
- Ahí Lya habla cada ~4 min y casi siempre dice lo mismo que el rastreador.
- Con el aullido al entregar (Toxic lo tiene), cada entrega suena dos veces.

**Evidencia:** escena `analisis156_combate-social_lya.lua`, una hora de subir de nivel con una misión tomada y una entregada cada 4 min.
- **«Acompáñame» con aullido (como Toxic): 14 globos.**
  - 12 son la misión «en su voz» (`SuVoz.lua:118-121`), en dos versiones que se alternan: «Hay que llevar el recado y hablar con quien te espera. / Solo hay que llevar el recado...».
  - 2 son festejos (récord, 10 misiones).
  - La plática no salió ni una vez: la voz de la misión ocupa cada turno del freno de 3 min.
- **30 sonidos**: `Bienvenida.lua:159` ×30, dos por entrega.
  - El aullido de `Dia.lua:184-187` va con `B.Aullar(true)`, que fuerza el sonido aunque «Sonidos de Alfa» esté apagado. No mira si estás en combate, en calma o en una instancia.
- **«Lo importante» (fábrica de una cuenta nueva): 3 globos por hora.** «Pocos»: 8.
- WTF de Toxic: `lya.frecuencia = "muchos"` y `lya.aullidoMision = true`.

**Propuesta:**
1. La misión «en su voz» solo cuando dice algo que el rastreador no dice: la de hablar con alguien, una sola vez por zona; o solo con «Contármela».
2. La plática con su propio espacio (8-10 min) y un tope de globos por hora: unos 8 en «Acompáñame».
3. El aullido de entrega por `N.SonarId`: respeta los sonidos de Alfa y la calma, nunca en combate y uno cada 30 s como mucho.

**Cómo se va a notar:** Lya habla la mitad de veces y casi siempre de algo nuevo; las entregas en racha no son una jauría.

**Esfuerzo:** S. **Riesgo:** bajo; `prueba_143_lya` y `prueba_127_lya` cubren la plática.

### C3. Las mazmorras de Forever (las que más juega Toxic) están vacías

**Qué nota el jugador hoy:**
- En el Salón de los Señores Feudales o en el Sitio de Excavación, Mazmorras no tiene jefes, rango de nivel, consejos ni botín.
- Lo que depende de eso no sale o sale vacío:
  - el mapa de adentro con sus jefes, el pin del jefe con su botín;
  - «Lya te dice lo tuyo ante un jefe», el plan y «Para ti en X»;
  - el resumen con «Completaste X».
- En las clásicas de nivel 52 o más y en las bandas no hay ni un consejo.

**Evidencia:** escena `analisis156_combate-social_forever.lua` (`D.Lista()` y `D.Jefes()` de cada una).
- `city-of-dalaran`, `excavation-site-wetlands`, `ruins-of-lordaeron` y `the-hall-of-thanes`: **jefes 0, nivel ?-?, consejos 0, botín 0**.
- De las 26 clásicas, **11 tienen consejos** (hasta Uldaman). Maraudon, Zul'Farrak, Profundidades de Roca Negra, el Templo Sumergido, Cumbre de Roca Negra, La Masacre, Scholomance, Stratholme y las 7 bandas: 0.
- WTF de Toxic (`instanceRuns` del guerrero):
  - 9 vueltas: Salón de los Señores Feudales ×5, Sitio de Excavación ×1, Cavernas de Brazanegra ×2 y Cuevas de los Lamentos ×1;
  - de 36 a 69 min cada una;
  - en `AlfaNucleoDB.mazmorras` no hay nada aprendido de las de Forever.
- Aprender un jefe nuevo al vencerlo cuesta **19,9 ms y 2,8 MB de basura** en un solo cuadro (escena `analisis156_combate-social_mazmorra.lua`, «jefe nuevo»; `Datos.lua:1501-1535`). Además borra los cachés, así que el siguiente jefe nuevo lo repite. Es lo mismo que rendimiento H6, pero aquí se ve que pasa en **la mayoría** de las vueltas de Toxic.

**Propuesta:**
1. Aprender las mazmorras de Forever del juego, sin webs:
   - del diario (`EJ_GetEncounterInfo`, `C_EncounterJournal.GetEncountersOnMap`), si Forever lo trae;
   - si no, de los `ENCOUNTER_START` de cada vuelta: nombre, orden y PNJ de `boss1..5`;
   - el nivel de `GetInstanceInfo`.
2. Compartirlo por «Alfa aprende» (Red `g`) para que la segunda persona de la hermandad ya lo tenga; luego `tools/aprende.py` lo pasa a los datos.
3. Consejos propios para las de nivel 52 o más y las de Forever, con el mismo formato que las 11 que ya tienen.
4. El índice de encuentros, hecho una vez al entrar (fuera de combate y por partes), sin borrar cachés.

**Cómo se va a notar:** la página de la mazmorra en la que estás deja de estar vacía, en las que más se juegan.

**Esfuerzo:** L (aprender y compartir) + M (consejos de 52-60 y bandas). **Riesgo:** medio. Lo aprendido debe pasar por los frenos de «Alfa aprende»: dos lobos o datos del juego.

### C4. Curación: los clics de curandero se ponen solos a los híbridos que hacen daño

**Qué nota el jugador hoy:**
- Un paladín de reprensión entra a un grupo. Los marcos de Alfa reemplazan a los del juego.
- Hace clic en el tanque para seleccionarlo y le lanza **Luz sagrada**.
- El clic derecho lanza **Destello de Luz** en vez de abrir el menú (no puede ni sacar a alguien del grupo).
- Lo mismo pasa con el druida feral, el chamán de mejora y el sacerdote de sombras.

**Evidencia:**
- `Marcos.lua:45,48` (`activo = true`, `ocultarBlizzard = true`).
- `Mapa.lua:264-281` (`M.Inicial`): la primera vez con cada personaje aplica `M.Recomendado()`, que es «curar» por **clase** (`Hechizos.lua:470-473`).
- El preajuste del paladín (`Hechizos.lua:391-394`) pone Luz sagrada a la izquierda y Destello a la derecha.
- «Curar y seleccionar», prendido si nunca se tocó (`Mapa.lua:105-117`).

**Propuesta:** elegir el preajuste por rama o rol (`N.Equipo.Rama`, `UnitGroupRolesAssigned`). Si no curas: «Básico» (izquierdo selecciona y derecho abre el menú). Las curas, en Mayús o Ctrl. Al cambiar de rama, `mapaPorRama` ya cambia el mapa.

**Cómo se va a notar:** el que hace daño no se lleva sorpresas en su primer grupo; el curandero sigue igual.

**Esfuerzo:** S-M. **Riesgo:** bajo-medio. Quien ya tiene su mapa no cambia; solo cambia la primera vez de cada personaje.

### C5. Entrar a una mazmorra: 4 avisos en 20 s, y lo de «antes de entrar» llega cuando ya entraste

**Qué nota el jugador hoy:** al cruzar el portal, en 20 s le salen:
- el anuncio grande de la zona;
- «Antes de [la mazmorra] te falta: Comida» con sonido, cuando ya no puede ir a comprar;
- «Entraste a [la mazmorra] · 7 jefes, 0 vencidos» con sonido;
- y Lya con «¡Nueva página en tu historia!».

En cada jefe vencido la primera vez sale «Descubriste a ?», a veces sin el nombre. Una caída del grupo da «Cayeron ante X» con sonido de importante.

**Evidencia:** escena `analisis156_combate-social_mazmorra.lua`, las Minas de la Muerte en grupo de 5, con 7 jefes, una caída y un jefe nuevo.

| Momento | Anuncios | Avisos | Lya | Sonidos |
|---|---|---|---|---|
| Entrar | 1 (`Zonas.lua:116`) | 2 (`Inicio/Listo.lua:250`, `Mazmorras/Vista.lua:1366`) | 1 (`TuHistoria`) | 2 (`Ventanas.lua:1684`) |
| Jefes 1-4 | 0 | 1 por jefe, «Descubriste a ?» (`Vista.lua:1371`) | 0 en «Lo importante», 1 por jefe en «Acompáñame» | 0 |
| La caída | 0 | 1, «Cayeron ante Jefe» (`Intentos.lua:180`) | 0 | 1 (`Ventanas.lua:1687`) |
| Salir | 1 | 0 | 0 | 0 |

- «Antes de X te falta» se revisa al entrar a la instancia (`Listo.lua:279-291`, `N.Despues(3)` tras `enMazmorra()`); su «Llévame» ahí no sirve.
- «Descubriste a ?»: `Vista.lua:1371` usa `a.nombre or "?"`. El nombre del jefe sale de `D.Jefes`, que se armó al entrar cuando el nombre del PNJ aún no llegaba (`Datos.lua:451-462`), y no usa el nombre que el juego da en `ENCOUNTER_END` (`Datos.lua:1563-1566`, `nombre`).
- (El banco no tiene `C_DamageMeter`: el resumen final y el podio no salieron. Por el código, el final se cuenta 3 veces: `Resumen.lua:546`, `Podio.lua:691,732` y `Lya/FinMazmorra.lua:212`.)

**Propuesta:**
1. «Antes de X te falta», al formar el grupo o al acercarse a la entrada (Rutas ya sabe la entrada), nunca adentro.
2. Una sola tarjeta de entrada: «Las Minas de la Muerte · 7 jefes · te falta comida», con «Ver jefes» y «Ver mapa». La página de «Tu historia» de Lya, al salir.
3. «Descubriste a X» con el nombre del encuentro (`nombre` de `ENCOUNTER_END`) si `j.nombre` falta.
4. El final, una tarjeta con «Ver el podio» adentro; Lya, una línea si la tarjeta ya salió.

**Cómo se va a notar:** al entrar, una sola cosa clara con lo que sirve; lo de comprar comida, cuando todavía hay tiempo.

**Esfuerzo:** S-M. **Riesgo:** bajo. `prueba_146_podio`, `prueba_147_mazmorras_combate` y `prueba_150_mazmorra_nivel`.

### C6. El consejo de cada jefe nunca sale; sale uno genérico sin nombre

**Qué nota el jugador hoy:**
- La opción «Lya te dice lo tuyo ante un jefe» (Mazmorras > Ajustes) nunca dice nada adentro.
- En «Acompáñame» sale en cambio «Ahora sigue el jefe 2 (2 de 7). Muévelo lo menos posible y aléjalo de los que andan sueltos.»: sin nombre y con un consejo de plantilla.

**Evidencia:**
- `AntesDelJefe.lua:127-129`: marca el consejo como dicho y luego llama `Lya.Decir(..., { id = "mazmorras.jefe" })` **sin `enMazmorra`**.
- `Cerebro.lua:190` devuelve «esperar» dentro de una instancia y lo no importante se pierde. El consejo de verdad (`Aj.Consejo(jefe, papel)`) nunca llega.
- Escena de la mazmorra con `AN_LYA=muchos`: 4 globos «Ahora sigue el jefe N (N de 7)» de `Lya/Jefes.lua`, ninguno de `AntesDelJefe`.

**Propuesta:** pasar `enMazmorra = true` y marcarlo dicho solo si habló. Que lo de `Lya/Jefes.lua` use el mismo consejo (`Aj.Consejo`) con el nombre del jefe, para que no haya dos sistemas.

**Cómo se va a notar:** antes de cada jefe, una línea útil para tu papel: «Rhahk'Zor: tú tanque, de espaldas al grupo».

**Esfuerzo:** S. **Riesgo:** bajo.

### C7. Combate: avisos uno encima de otro en el centro

**Qué nota el jugador hoy:** dos textos encimados justo en el centro de la pantalla, en lo más intenso de la pelea.

**Evidencia** (posiciones de fábrica en el código):
- `Cuidar.lua:89-90`: «¡Va por tu curandero!», 340×60 en CENTER 0,200, estrato HIGH. Cae en el mismo punto que el aviso para cortar, `Corte.lua:103` (CENTER 0,200).
  - Un tanque oye los dos a la vez cuando un enemigo suelto lanza algo.
  - Cuidar **no se puede mover**: no es `M.Marco` y no está en «Acomodar la pantalla».
- `SalDeAhi.lua:51-52`: 320×64 en 0,140, encima del aviso de reacción, `Reacciones.lua:69` (300×52 en 0,130). Se enciman unos 48 px de alto.
- La línea del porqué (`Rotacion.lua:375`, bajo el ícono en 0,-170) y la barra de golpe (`Golpe.lua:64`, 0,-222).

(Medido: en plena pelea, nada de Combate toma el ratón; según `RATON_RESUMEN`, solo la flecha.)

**Propuesta:** una sola columna central con lugares fijos: arriba corte y cuidar en la misma tarjeta, abajo reacción y sal de ahí. Cuidar movible con `M.Marco` y en Acomodar. Golpe y porqué no se enciman.

**Esfuerzo:** S. **Riesgo:** bajo; solo cambian posiciones de fábrica, y quien ya movió los marcos los conserva.

### C8. Reiniciar estando muerto, y la caída que espera 10 min para hablar afuera

**Qué nota el jugador hoy:**
- Su grupo cae y él libera el espíritu (aparece afuera). Alfa le ofrece «¿Reiniciar la mazmorra?» con su grupo todavía adentro.
- La frase de Lya por la caída espera a que salga y la dice ya afuera, fuera de lugar.

**Evidencia:**
- `Reiniciar.lua:106-127` solo mira si `dentro()` cambió; no revisa si estás muerto o eres fantasma.
- `Cerebro.lua:45,475,1254`: lo importante espera hasta 600 s y la muerte dentro de una instancia queda para afuera.

**Propuesta:** no ofrecer reiniciar si estás muerto o eres fantasma (`Fm.Muerto` de `FinMazmorra.lua`), ni si alguien del grupo sigue en la instancia. Que la frase de la muerte caduque si fue adentro.

**Esfuerzo:** S. **Riesgo:** bajo.

### C9. Hoy y Lya repiten lo mismo: buff cada 3 min, posada, nivel, «¡Repara!» mudo

**Qué nota el jugador hoy:**
- «Te falta tu buff» tras casi cada pelea: Grito de batalla dura 2 min y las bendiciones 5.
- Al llegar a la posada, 2 o 3 mensajes que dicen lo mismo.
- En los niveles 10, 20... hasta 4 avisos del nivel.
- Con Lya a la vista, el «¡Repara tu equipo!» urgente sale **sin sonido** y con la misma cara que un chiste de salchichas.

**Evidencia:**
- `Inicio.lua:67` (`buffCada = 3`) y `Recordatorios.lua:663-670`, que revisa tras cada pelea.
- `K.AvisoPorLya` (`Cerebro.lua:1392-1440`) pasa todo como `pedido = true` sin `tono` ni `sonido`: el sonido de `Recordatorios.lua:230-234` (`sonido = urgente`) se pierde.
- Medido en la escena de Lya: al subir de nivel salen juntos el anuncio «¡Nivel 24!» (`Nivel.lua:411`) y «X ya es para ti» de Mazmorras (`Reemplazos.lua:110`, con sonido), con 4 s de diferencia. La racha de nivel la cubre experiencia H6.

**Propuesta:**
- `buffCada` a 10 min y omitir los buffs de menos de 10 min de duración.
- Por Lya solo lo de prioridad 3 o más; lo de prioridad 1-2 o con sonido, como aviso.
- «X ya es para ti» dentro del anuncio de nivel, como botón.

**Esfuerzo:** S. **Riesgo:** bajo.

### C10. Rotación: barata en tiempo, pero es el 85 % de la basura de Alfa en pelea

**Qué nota el jugador hoy:** nada directo. En peleas largas, la basura se junta y el recolector puede dar pequeñas pausas en equipos lentos.

**Evidencia:** escena de la pelea (60 s a 20 cuadros por segundo).
- `combate.rotacion` corre 300 veces (cada 0,15 s): **0,47 ms/s** (0,09 ms cada vuelta) y **3,35 MB de basura por minuto (56 KB/s)**.
- Todo Alfa en esa pelea: 129 ms y 3,96 MB. La rotación es el 85 % de la basura; después vienen `combate.cuidar` (95 KB) y `mundo.lineaJuego` (91 KB).
- El tiempo está bien. La basura sale de las tablas por vuelta en `Prioridad.lua` (`c`, `out`, `vistos`, una fila por candidata en l.560, `{ "HELPFUL","HARMFUL" }` en l.171, la función de orden en l.567).

**Propuesta:** tablas que se reusan (filas, listas constantes fuera del ciclo, comparador fijo). `P.Enemigos` guardado 0,5 s. El reloj a 0,25 s más eventos (`SPELL_UPDATE_COOLDOWN`, `UNIT_POWER_FREQUENT` y `UNIT_AURA` del jugador y del objetivo).

**Cómo se va a notar:** pelea sin basura de Alfa (meta: menos de 10 KB/s) y el mismo ícono.

**Esfuerzo:** M. **Riesgo:** bajo; hay pruebas de prioridad en `prueba_130_combate`.

### C11. Recargas largas sin tope arriba

**Qué nota el jugador hoy (probable, por verificar en el juego):** al usar la Piedra de hogar, Imposición de manos o Retorno astral sale bajo el personaje un ícono contando «59:12» hasta por una hora.

**Evidencia:** `Recargas.lua:241-256`: entra todo lo de `recargasMin` (30 s) o más, sin máximo; su reloj de 0,5 s sigue vivo mientras haya una.

**Propuesta:** en la barra solo hasta 10 min; lo más largo, en la página de Combate.

**Esfuerzo:** S. **Riesgo:** nulo.

### C12. La Red: sana. Lo único que sobra son respuestas a todos

**Qué nota el jugador hoy:** nada. Es la buena noticia: con muchos lobos no se satura ni desconecta.

**Evidencia:** escena `analisis156_combate-social_red.lua`.

| Medida | Resultado |
|---|---|
| De fábrica (sin compartir), 15 min tras entrar | **18 mensajes (1,2/min, 324 bytes)**, pico 3 en un segundo: `1g` ×10 (Alfa aprende), `1k` ×4 (censo), `1t` ×2, `1i`, `1b` |
| Compartiendo la ubicación, 15 min | **29 (1,9/min)**. `1P` sale 1 por minuto porque nadie más habla (`SOLO_ENVIO`); bien pensado |
| Oír 1 170 posiciones de 39 lobos (5 min) | **0,032 ms y 1,8 KB por mensaje**. 39 lobos son 3,9 por segundo, es decir 0,12 ms/s |
| 39 respuestas del censo | 2 ms y 216 KB |

**Lo que sobra:**
- A cada «¿quién anda?» del censo, cada lobo responde a **toda la hermandad** (`Censo.lua:131-137`, por GUILD). Con 40 conectados son 39 mensajes por cada lobo que entra. Mejor responder por susurro a quien preguntó, o no preguntar si el censo guardado tiene menos de 10 min.
- Viajes reenvía cada día lo medido (`Viajes.lua:43,180-197`; hasta 150 mensajes a 20 por minuto).
- El prefijo «Alfa» del grupo (`Grupo.lua:293-305`) manda en bucle sin la cola de la Red. Cada tipo tiene un freno de 2 s, así que lo peor sostenido es 1,5/s si el registro, la experiencia y el paso cambian a la vez. No lo pude medir: la escena del grupo no armó la lista.

**Esfuerzo:** S cada uno. **Riesgo:** bajo; `prueba_133_manada` y `prueba_143_manada`.

### C13. La Jauría se ve vacía para casi todos

**Qué nota el jugador hoy:**
- La página dice cosas que no pasan: el mapa de la manada, Seguir, guaridas, «¿Quién tiene...?», la semana, el botín y el mentor.
- Todo eso necesita que **los dos** prendan algo que viene apagado.
- El clan muestra «Texto de ejemplo: el clan lo ajusta» a todos.

**Evidencia:**
- `Manada.lua:63` (`compartir=false`), `:69` (`guaridaAbierta`), `:81` (`quienTiene`), `:83-84` (semana y logros), `:89` (`botinCompartir`), `Mentor.lua:60`, `Ignorados.lua:39`.
- `Clan.lua:23,29` (texto de ejemplo) y `:40` (`oficiales = {}`: «Quiero unirme» siempre manda al Discord).
- WTF de Toxic: apagó `manada.capaGrupo`, `manada.capaJauria` y `party.panel` (el panel del grupo).

**Propuesta:**
- Cada sección con su estado vacío honesto: «3 lobos de tu hermandad usan Alfa (censo); ninguno comparte su ubicación», con un botón para prenderlo.
- Esconder lo que nadie de tu hermandad comparte.
- Quitar el texto de ejemplo hasta que el clan lo escriba.

**Esfuerzo:** S-M. **Riesgo:** bajo.

### C14. Otras cosas que no funcionan o nadie encontraría

- **La guía terminada nunca se festeja.** Lya escucha `GUIDE_COMPLETED` (`Festejos.lua:159`), que ya nadie emite; el motor propio emite `ALFA_GUIA_FIN` (`Rutas/MotorPasos.lua:865`). (S)
- **Hechizos de clase y «Cuéntame mi día».** Los primeros salen aunque elijas «Cuando la llame» (`Clase.lua:345`, `pedido=true`). El segundo se va al chat en «Lo importante» (`Dia.lua:142` sin `pedido`). (S)
- **Ajustes de Lya sin interruptor.** `lya.pausa`, `horaReal`, `festejos`, `recuerdos`, `loreMisiones` y `llegar` no están en su página ni en la búsqueda (`Lya/Pagina.lua:463-550`). (S)
- **Talentos.** `builds.inspeccion` se lee (`Inspeccion.lua:298`) pero no tiene interruptor. El pedido de inspección no caduca (`:271`). Toxic apagó `talents.reminder`. (S)
- **La página La Jauría.** Volver a abrirla cuesta 36-38 ms, la más lenta de mi área (`perfil.py --paginas`). Combate, 24 ms y 3,6 MB cada vez. (Lo de Manada lo trae rendimiento H7.) (M)

---

## 3. Lo que está bien (no tocar)

- **Nada protegido en pelea.** 0 bloqueos en las 7 escenas:
  - Curación no hace `SetAttribute` en combate: espera en `porAplicar`.
  - Caída, Revivir y Maná esperan con `N.FueraDeCombate`.
  - Nada de Combate toma el ratón en plena pelea (medido).
- **Valores secretos bien tratados:** `issecretvalue` primero, `SetAlphaFromBoolean`, y `SetValue`/`SetText` reciben el secreto tal cual.
- **La Red de La Jauría:**
  - Cola a 1/s con ráfaga de 3; el mensaje nuevo reemplaza al viejo del mismo tipo.
  - Pausa en banda y en peleas grandes; nada sale dentro de instancias.
  - La posición baja a 1 por minuto si nadie oye.
  - Marcas de facción y versión, corte a 255 sin partir letras.
  - Oír cuesta 0,03 ms por mensaje.
- **Lya en «Lo importante» (fábrica nueva): 3 globos por hora.** La cola de lo importante caduca hacia «Lo que me perdí» y hay una sola voz con Hoy para reparar, bolsas y entregar.
- **Un jefe conocido al vencerlo: 0,1-0,6 ms** (escena de la mazmorra). Los 20 ms son solo del jefe nuevo (C3).
- **Combate y Curación en una banda de 40:**
  - Con la vida secreta, prender o apagar Curación y la rotación, la amenaza y el medidor no cambia el costo medible (`analisis156_combate-social_banda2.lua`: 4,3 contra 4,7 ms/s, igual basura).
  - El banco no crea los botones seguros, así que esto mide los oyentes, no el pintado.
  - Pasar de grupo a banda de 40: 1 ms, sin rehacer los marcos si no cambiaste tamaños.
- **Medidor:** repinta por firma, dos veces por segundo como mucho y solo si alguien lo mira. El resumen de pelea viene apagado de fábrica.
- **Marca de misión en placas:** guarda lo visto por GUID, no lee el cuadro en combate y junta las placas nuevas.

---

## 4. Ideas grandes (aparte, con su costo)

1. **«Alfa conoce Forever» para mazmorras (L, 2-3 equipos).**
   - Aprender del juego, en cada vuelta, los jefes de las mazmorras propias de Forever: encuentro, nombre, orden, PNJ y su botín al saquearlo.
   - Compartirlo por la Red `g` con el freno de dos lobos, pasarlo a los datos con `tools/aprende.py` y escribir consejos propios.
   - Es lo que más se nota en el juego real de Toxic (6 de 9 vueltas).
2. **Un director de la pantalla central de combate (M).**
   - Un solo lugar para corte, cuidar, reacción, sal de ahí, jefes y cuenta, con prioridad, sin encimarse, con un sonido por evento y un presupuesto de sonidos por minuto (por ejemplo 6).
   - Cierra C1 y C7 de raíz y deja espacio a lo que venga.
3. **Presupuesto de voz por hora (M).**
   - Que Lya, Hoy y los avisos de los módulos compartan un presupuesto (globos y sonidos por hora según «Acompáñame», «Pocos» o «Lo importante»), con lo importante por encima.
   - Hoy cada uno tiene su freno y se suman; experiencia H3 llega a lo mismo por otro lado.

---

### Escenas de esta área (todas solo miden; ninguna falla)

| Escena | Qué mide |
|---|---|
| `tools/banco/analisis156_combate-social_comun.lua` | ayudantes: reloj fiel, cuentas, tiempos |
| `analisis156_combate-social_pelea.lua` | sonidos, rotación, centro y ratón en 60 s de pelea |
| `analisis156_combate-social_lya.lua` | 3 horas: «Acompáñame» con aullido, «Lo importante», «Pocos» |
| `analisis156_combate-social_mazmorra.lua` | una vuelta a las Minas de la Muerte (`AN_LYA=muchos` para «Acompáñame») |
| `analisis156_combate-social_forever.lua` | qué saben los datos de cada mazmorra |
| `analisis156_combate-social_red.lua` | tráfico de salida y costo de oír |
| `analisis156_combate-social_banda.lua` y `_banda2.lua` | banda de 40 con y sin perfil |
| `analisis156_combate-social_paginas.lua` | muestreo al reabrir páginas: domina el simulador de marcos del banco, así que no sirve para atribuir |

Ninguna escena usó `BANCO_GUARDADAS`.
