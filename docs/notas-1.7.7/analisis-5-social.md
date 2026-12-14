# 5 — Comunicación y lo social (análisis para la 1.7.7)

Área: comunicación y lo social (pedido 1 de Toxic: «la comunicación, el tema social… lo hemos dejado un poquito de lado»).
Solo análisis: no se tocó nada del repositorio ni del juego. Todo lo que se leyó del juego fue con lectores de solo lectura que
no imprimen nombres (`tools/leer_juego.py --detalle` y tres lectores propios en esta carpeta: `contar_social.py`,
`ajustes_social.py`, `hermandad_si.py`).

Convenciones: **H** = hecho con evidencia (`ruta:línea` o comando y lo que salió). **I** = interpretación. **S** = supuesto
(no comprobado). «Mi manada» es la página de `src/Alfa_Manada`; «la red» son los mensajes ocultos entre usuarios de Alfa
(`Red.lua`, prefijo `AlfaManada`) y «el grupo con Alfa» los del prefijo de grupo (`Alfa_Manada/Grupo.lua`, `RutaGrupo.lua`).

---

## 0. Resumen

1. **Lo social de Alfa está construido casi todo sobre la red, y para Toxic la red está vacía.** De los 52 archivos de
   `src/Alfa_Manada`, 23 necesitan que el otro tenga Alfa para hacer lo suyo y 10 más en parte (tabla de la sección 2).
   En lo guardado de Toxic: `censo` 0 personas, 12 botones de «Mi manada» nunca tocados en 3 días, y el personaje que juega
   no está en una hermandad (`hermandadVista = false`). Lo que sí usó es lo que sale del juego: «Seguir» (2 veces).
2. **Lo que sirve aunque el otro no tenga Alfa ya existe a pedazos** (Conexiones, Vigilar, Saludo, Con quién cazaste,
   Compartir misión, el mapa del grupo por `C_QuestLog.IsUnitOnQuest`), pero el recuadro y el botín del grupo solo hablan
   cuando el compañero tiene Alfa (`RutaGrupo.TextoMeta`, `AlfaGrupo.Necesitan`).
3. **Hay promesas que no se cumplen sin red:** «Llamar a la manada» en la misión de élite, «Cambiar de plano» →
   «Preguntar a la manada», y la pregunta «¿La haces con tu manada o la saltas?». Para la misma misión de grupo el
   recuadro puede pedir dos veces lo mismo (la pregunta y luego el aviso de élite, con el mismo título).
4. **Quedó a medias:** la sonda G7 (`GruposJuego.lua`) ya tiene su respuesta «NO» y sigue en el código; `party.waitForGroup`
   es un ajuste de fábrica que nadie lee.
5. **Para las pestañas (pedido 2, otro equipo):** Toxic ya intentó hacer pestañas «Clan» y «Hermandad» con la herramienta del
   juego; quedaron sin tipos de mensaje y cerradas. Todo lo que Alfa escribe va a `DEFAULT_CHAT_FRAME` (General), también el
   eco del chat de misiones: una pestaña «Grupo» no lo vería.
6. **Recomendación:** primero lo que el juego ya sabe (sin red), quitar las promesas sin red y juntar lo repetido (candidatos
   S1, S2, S9, S5, S6, S7, S8); después «Tu gente» con amigos y hermandad (S3, S4) si Toxic confirma que juega con ellos.
   Nada de funciones de red nuevas en esta versión.

---

## 1. Qué se miró

| Fuente | Cómo |
|---|---|
| Código de Alfa | `src/Alfa_Manada/*.lua` (52 archivos, 20 954 líneas: `wc -l *.lua`), `src/Alfa_Comodidades/{Chat,Charla,Conexiones,Pedido,Pendientes,Peticiones,CopiarNombre,Flechas,Pagina}.lua`, `motor/Alfa/Quests/PartyChat.lua`, `src/Alfa_Lya/EnGrupo.lua`, `src/Alfa_Rutas/{RutaGrupo,MapaGrupo,Grupo,Previas,Rastreador,Pagina}.lua` |
| Valores de fábrica | `tools/banco/referencia/fabrica.json` (líneas 194-251 Comodidades, 394-441 `manada.*`, 656-666 `party.*`, 718-737 `qol.*`, 836-876 `rutas.*`) |
| Código del juego (rama forever) | `git -C referencia/wow-ui-source show HEAD:…` de `Blizzard_ChatFrameBase` (FloatingChatFrame, ChatFrame, ChatFrameUtil, ChatFrameFilters, ChatFrameEditBox) y la documentación generada (`ChatInfo`, `ChatConstants`, `PartyInfo`, `QuestLog`, `FriendList`, `GuildInfo`, `RaidMarkers`) |
| Lo guardado del juego (13/12 04:23, solo lectura) | `tools/leer_juego.py --detalle` → `leer_juego.txt`; `contar_social.py`, `ajustes_social.py`, `hermandad_si.py` (sin nombres); `chat-cache.txt` del personaje leído a mano (su ruta trae cuenta, reino y personaje: no se copia) |
| Notas de antes | `docs/REGLAS-BLIZZARD.md`, `docs/RED.md`, `docs/notas-1.7.0/grupos.md`, `docs/notas-1.7.1/ruido.md`, `docs/notas-1.7.1/jugada-1.md`, `docs/notas-1.5.6/analisis-combate-social.md` |

---

## 2. Inventario (a)

«¿Necesita Alfa en el otro?»: **Sí** = sin otro usuario de Alfa no hace nada; **Parcial** = una parte sirve sola; **No** =
sirve con datos del juego o tuyos. La columna es **I** (leída de la cabecera de cada archivo); lo demás es **H** del código y
de `fabrica.json`.

### 2.1 Comodidades (el chat y las peticiones)

| Archivo | Qué hace | De fábrica | Cómo se llega | ¿Alfa en el otro? |
|---|---|---|---|---|
| `Chat.lua` | Viste las ventanas del chat (fondo, pestañas, caja para escribir, letra). Solo `hooksecurefunc` a `FCF_OpenNewWindow`, `FCF_OpenTemporaryWindow`, `FCF_DockUpdate` (l. 275) y `FCFTab_UpdateColors`; no escribe campos en marcos de Blizzard (cabecera l. 22-25). **No crea pestañas.** | `comodidades.chat` sí, `chatPestanas` sí, `chatBotones` no | Solo; Ajustes > Ayudas automáticas > Estilo del chat (`Pagina.lua` 175-190) | No |
| `Charla.lua` | Hora en el chat (`chatHora`), nombres con color de clase (`chatClase`), copiar el chat (`chatCopiar`, `/alfa copiar`), historial de susurros 30 personas × 50 líneas (`susurros`, `/alfa susurros`), filtro de spam (`spam`, `/alfa filtrado`). Un solo filtro para todos sus eventos (l. 490-493). | hora no, clase no, copiar sí, susurros no, spam no | Ajustes > «Tu chat» (`Pagina.lua` 67-111) y comandos | No |
| `Conexiones.lua` | A «X se ha conectado» le agrega clase, nivel, zona y nota (amigos o hermandad) y un enlace [Invitar] (`C_PartyInfo.InviteUnit`). Se calla con `N.SocialEnPausa`. | `conexiones` sí, `conexionesInvitar` sí | Solo | No |
| `Pedido.lua` | Invita a quien te susurra «inv». | `invitarSusurro` no | Ajustes | No |
| `Pendientes.lua` | Susurros que llegan en pelea o ausente: un aviso al terminar con «Responder a X» y «Ver todos». | `susurrosPendientes` sí, `susurrosSonido` sí | Solo | No |
| `Peticiones.lua` | Aceptar invocación, resurrección, grupo de amigos; rechazar duelos, hermandades, grupos de extraños. | todos `qol.*` en no (`fabrica.json` 718-737) | Ajustes | No |
| `CopiarNombre.lua` | «Copiar el nombre» en los menús `MENU_UNIT_*` (l. 24, 89-92). | `copiarNombre` sí | Clic derecho en un jugador | No |
| `Flechas.lua` | Flechas para moverte en la caja del chat. | `chatFlechas` no | Ajustes | No |

### 2.2 El chat de misiones

| Archivo | Qué hace | De fábrica | Cómo se llega | ¿Alfa en el otro? |
|---|---|---|---|---|
| `motor/Alfa/Quests/PartyChat.lua` | Tu avance de misiones en una línea («Pieles 5/5», «lista para entregar», «¡Misión completada!»). Solo, en tu chat; con `party.chat`, al chat del grupo o de la instancia, una cada 1,5 s (`GAP`, l. 56), esperando si el juego bloquea el chat; nunca a una banda; con `chatOnlyNeeded` calla si todos tienen Alfa (cabecera l. 14-21). El eco local va a `DEFAULT_CHAT_FRAME` (`aTuChat`, l. 203-206). | `party.chat` no, `chatEcho` sí, `chatHideOthers` no, `chatLoot` sí, `chatOnlyNeeded` no (`fabrica.json` 656-660) | Ajustes > Misiones > Grupo; la bienvenida lo pregunta | No (lo lee quien sea) |

### 2.3 Mi manada (`src/Alfa_Manada`)

Página: «Mi manada» en el menú (junto a Lya; `motor/Alfa/UI/Options.lua`, `SECCIONES` l. 2580-2592). La página tiene
**46 filas con interruptor** (`grep -c 'interruptor("' src/Alfa_Manada/Pagina.lua` → 46) y lo plegado «Más de la manada»
(`MAS`, `Pagina.lua:2113`). Comando raíz `/alfa manada` (subcomandos en `Manada.lua` 295-347) y sueltos: `aprende`, `lobos`,
`cita`, `companeros`, `encargo`, `party`, `ignorados`, `plano`, `mentor`, `nota`, `spot`, `semana`, `avisame`.
Ubicación compartida (`manada.compartir`) **apagada** de fábrica (`fabrica.json:405`): todo lo que pide tu posición espera esa
pregunta.

| Familia | Archivos | De fábrica (`manada.*`) | Cómo se llega | ¿Alfa en el otro? |
|---|---|---|---|---|
| Base de la red | `Red.lua`, `Canal.lua` (canal oculto por facción), `Util.lua`, `Manada.lua`, `Textos.lua`, `Pagina.lua`, `LoQueCompartes.lua` | — | Solo | (infraestructura) |
| Tu grupo con Alfa | `Grupo.lua` (avance de misiones por el prefijo de grupo), `GrupoBotin.lua` (botín de misión que le falta a alguien), `GrupoPanel.lua` (panel con el paso de cada quien) | `party.share` sí, `show` sí, `lootNeeds` sí, `panel` sí | Solo al entrar en grupo; `/alfa party` | **Sí** |
| Buscar y llamar | `Buscador.lua` («¿Quién hace esta misión?», Red `1m/1n`), `CazanContigo.lua` (ventana; arriba «Tu grupo», «¿Todos listos?» y «Pasar el mando» con botón seguro), `Llamado.lua` (`1A/1B`), `QuienVa.lua` (lobos para la mazmorra), `Juntos.lua` (`1M`), `Tablon.lua`, `Cita.lua`, `Encargos.lua` | `llamados` sí, `quienVa` sí, `cazarJuntos` sí, `tablon` sí, `citas` sí, `encargos` sí | Botón de la manada en un objetivo del rastreador, clic derecho «Buscar quién la hace» (`Rastreador.lua` 721-734, 867-888), aviso de élite, comandos | **Sí** (CazanContigo: Parcial) |
| La hermandad | `Censo.lua` (quién de tu hermandad usa Alfa, `1k`), `Hermandad.lua` (una pregunta para compartir clase, nivel, semana y logros), `Saludo.lua` (al entrar, quién anda conectado), `Bienvenida.lua`, `Clan.lua`, `Invitar.lua` («Invitar al clan» en el clic derecho) | `censo` sí, `saludo` sí, `bienvenida` sí, `invitarMenu` sí | Solo y clic derecho | Censo/Hermandad **Sí**; Saludo, Bienvenida, Invitar **No** |
| Personas | `Companeros.lua` (con quién cazaste: 100 personas, 60 días, notas y estrellas), `Vigilar.lua` («Avisarme cuando se conecte»), `Callados.lua`, `Ignorados.lua`, `Ficha.lua` (`1h`), `Gente.lua` (tu grupo por la API + usuarios de Alfa; «ni la lista de la hermandad ni la de amigos», l. 1-3), `Seguir.lua` | `companeros` sí, `vigilar` sí, `ficha` sí, `ignoradosCompartir` no | `/alfa companeros`, `/alfa avisame`, clic derecho, página | Companeros, Vigilar **No**; Gente, Seguir **Parcial**; Callados, Ignorados, Ficha **Sí** |
| Mapa y planos | `Mapa.lua` (capas grupo y manada), `Guaridas.lua` (tu capa por el GUID; abrir/pedir entrar), `Plano.lua` («lleno de cazadores»), `Cerca.lua` («un lobo anda cerca») | `capaGrupo` sí, `capaJauria` sí, `minimapa` sí, `guaridaVisible` sí, `guaridaAbierta` no, `planoAviso` sí, `lobosCerca` sí | Solo y página | Mapa, Guaridas, Plano **Parcial**; Cerca **Sí** |
| Compartir y crecer | `Compartir.lua` (`1r`), `Notas.lua`, `Botin.lua`, `QuienTiene.lua`, `Logros.lua`, `Semana.lua`, `Mentor.lua`, `Marcador.lua`, `Aprende.lua`, `Viajes.lua`, `Reloj.lua` | `recibirRutas` sí, `notas` sí, `botin` sí, `quienTiene` **no**, `logros` sí, `semanaLogros` sí, `mentor` sí, `aprendeCompartir` sí, `rarosReloj` sí; los `*Compartir` en no | Página y comandos | **Sí** (Aprende, Viajes, Notas, Reloj: Parcial) |
| Lo tuyo sin nadie | `Insignias.lua`, `Retrato.lua`, `Hazanas.lua` (solo tuyas, nada se envía), `Raro.lua` (calavera con botón seguro), `Rezagados.lua` | `insigniaRetrato` sí, `hazanas` sí, `marcarRaro` sí, `rezagados` **no** (1.5.9: hacía ruido) | Solo | **No** |
| A medias | `GruposJuego.lua` (sonda G7 de solo lectura para `/alfa confirmar`) | — | `/alfa confirmar` | — |

Cuenta (I): **23 archivos «Sí»**, **10 «Parcial»**, **12 «No»**, **7 de base** (52).

### 2.4 Lya y Rutas

| Archivo | Qué hace | De fábrica | Cómo se llega | ¿Alfa en el otro? |
|---|---|---|---|---|
| `src/Alfa_Lya/EnGrupo.lua` | Las Lyas del grupo se saludan y platican (`1Y` por susurro oculto o prefijo `AlfaLya`); nada en pelea ni en instancias (l. 1-20). | `lya.manada` sí | Solo | **Sí** |
| `src/Alfa_Rutas/RutaGrupo.lua` | `3S/3W/3P` por PARTY: qué lleva cada quien, «Pedírselas», «Seguir su ruta», y `TextoMeta` («Ana 3/10 · Leo 10/10») bajo el objetivo del recuadro (l. 339-374). | `rutas.rutaGrupo` sí, `rutaGrupoMinimapa` sí | Solo, en grupo | **Sí** |
| `src/Alfa_Rutas/MapaGrupo.lua` | Las misiones de tu grupo en el mapa, con `C_QuestLog.IsUnitOnQuest` (l. 94-95). | `rutas.mapaGrupo` sí (Toxic la apagó) | Capa del mapa | **No** |
| `src/Alfa_Rutas/Grupo.lua` | Aviso de élite con «Llamar a la manada» (l. 133-155) y «X no tiene Y: Compartir» con `IsPushableQuest` + `IsUnitOnQuest` (l. 190-198, 279-292; `QuestLogPushQuest` solo con tu clic, l. 269-277). | `avisoElite` sí, `compartirMisiones` sí | Sugerencia del recuadro | Élite: **Sí** para su botón; Compartir: **No** |
| `src/Alfa_Rutas/Previas.lua` | «Misiones de tu grupo» y el plan para llegar a una misión que lleva tu grupo; `DelGrupo` sale solo de `RutaGrupo` (l. 148-167); `porElJuego` recorre misiones con `IsUnitOnQuest` y se rinde si «dice que sí a todo» (l. 271-290). | — | Mis misiones (tarjetas), mensaje del juego al compartir | Mayormente **Sí** |
| `src/Alfa_Rutas/Rastreador.lua` | Menú del objetivo: «Compartir con mi grupo», «Buscar quién la hace», «Busco grupo para esta misión» (l. 721-734); botón de la manada con su número (l. 867-888); `TextoMeta` (l. 1204-1206); `preguntaGrupo` (l. 2590-2604); la guarida en la cabecera (l. 3195-3200). | `behavior.groupQuests` = "ask" (`fabrica.json:28`) | El recuadro | Mixto |

---

## 3. Lo que dice el juego de Toxic (H, solo lectura, 13/12 04:23)

| Hecho | Evidencia |
|---|---|
| Instalada la 1.7.6; lo último jugado, la 1.7.5. Un solo personaje con Alfa (guerrero 37). | `leer_juego.txt` l. 5-7 |
| 3 días medidos: 7 entradas, 42 aperturas. «Mi manada» se abrió 7 veces; en ella solo se tocó «Seguir» (2). | `leer_juego.txt` l. 80-83 |
| 12 botones de «Mi manada» sin tocar: Abrir mi guarida, Cambiar, Cambiar de plano, Copiar, Dejar de compartir todo, el del clan, Llamar a la manada, Pedir entrar, Proponer, Quiero unirme, Seguir a …, Ver. | `leer_juego.txt` l. 84, 87 |
| En «Mis misiones», «Misiones de tu grupo» nunca se tocó. | `leer_juego.txt` l. 91 |
| `/alfa confirmar`: «NO: El buscador de grupos del juego — El juego no deja armar grupo para ninguna de 15 misiones tuyas (1.7.2)». | `leer_juego.txt` l. 68 |
| Sin ver todavía: «Cuántos de tu hermandad usan Alfa». | `leer_juego.txt` l. 73 |
| `AlfaNucleoDB.manada`: `censo` 0, `companeros` 68, `primeraCaza` 68, `callados`/`cazados`/`citas`/`notas`/`vigilados` 0, `gruposJuego` 9, `consentimiento` 2. Lo de la manada pesa 24 KB. | `contar_social.py`; `leer_juego.txt` l. 94 |
| El personaje no estaba en una hermandad en su último guardado: `AlfaNucleoCharDB.manada.hermandadVista = false` (se guarda `nombre or false`, por personaje). | `hermandad_si.py`; `src/Alfa_Manada/Bienvenida.lua:34, 60-61` |
| Alguna vez estuvo en grupo con alguien que sí traía Alfa: `AlfaDB.partySyncTold = true`, que solo se anota al llegar el mensaje de un compañero con Alfa. | `ajustes_social.py`; `src/Alfa_Manada/Grupo.lua:492-506` |
| Ajustes que cambió: `manada.compartir` sí; `capaGrupo` y `capaJauria` no; `party.chat`, `chatEcho`, `chatHideOthers`, `chatOnlyNeeded` sí; `party.panel` no; `rutas.mapaGrupo` no; `qol.acceptPartyFriends`, `acceptResurrect`, `acceptSummon`, `repairGuild` sí. Ninguno del chat de Comodidades. | `ajustes_social.py` |
| Ventanas del chat: 1 «General» con todos los tipos; 2 «Registro de combate» acoplada; 3 reservada; **4 «Clan» y 5 «Hermandad» sin ningún tipo de mensaje, ocultas y sin acoplar**; 6-10 sin nombre. | `chat-cache.txt` del personaje (solo lectura) |
| Ese estado es justo lo que deja cerrar una ventana: `FCF_Close` la desacopla, la oculta y le quita todos los grupos y canales. | `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:1766-1798` (copia en esta carpeta) |

**I:** Toxic hizo las pestañas «Clan» y «Hermandad» con la herramienta del juego y las cerró. Lo que falló no fue poder crearlas
sino dejarlas como él quería (S: no sabemos por qué las cerró). Esto es para el equipo de pestañas.

---

## 4. Diagnóstico (b), con la fórmula del problema

### P1. La red está vacía y la página lo esconde mal
- **Proceso:** abrir «Mi manada» para ver a tu gente o pedir ayuda.
- **Síntoma:** 12 de sus botones nunca se tocaron; el único usado es «Seguir», que sale del juego (tu grupo).
- **Evidencia:** `leer_juego.txt` l. 83-87; `censo` 0 (`contar_social.py`); `Gente.lua:1-3` («Nada más: ni la lista de la
  hermandad ni la de amigos»).
- **Impacto:** la página más social de Alfa no le da nada a quien juega con gente que no usa Alfa; 46 interruptores para cosas
  que no van a pasar.
- **Solución actual y su límite:** desde la 1.5.7 las secciones de la red se pliegan si nadie comparte (`Hm.Plegar`,
  `Pagina.lua` 1272, 1417, 1647; `docs/notas-1.5.6/analisis-combate-social.md`, C13). El límite: se pliega, pero no se pone nada
  del juego en su lugar (amigos, hermandad, con quién cazaste).
- **Hipótesis de causa:** el módulo nació para el clan (todos con Alfa); lo que sirve sin Alfa se agregó suelto en otros lados.

### P2. Promesas que dependen de la red, ofrecidas sin red
- **Proceso:** el recuadro avisa de una misión de élite; Lya avisa que «esto está lleno».
- **Síntoma:** «Llamar a la manada» y «Cambiar de plano» → «Preguntar a la manada» → «te aviso» … y nadie contesta.
- **Evidencia:** `Gr.PuedeLlamar()` solo pregunta si existe la función (`src/Alfa_Rutas/Grupo.lua:113-118`) y el aviso pone
  «Mejor con la manada: llámala y cacen juntos.» con «Llamar a la manada» (l. 144-149); `Ll.Llamar` manda `1A` y dice «Te
  aviso quién viene» sin saber si alguien escucha (`Llamado.lua:61-74`); `Pl.Revisar` sugiere «¿Nos cambiamos de plano?»
  (`Plano.lua:208-216`) y sin nadie sale «Nadie de la manada anda en otro plano… ¿Le pregunto a la manada?» (`Plano.lua:146-151`).
  La red sí sabe si oyó a alguien: `R.UltimoOido()` (`Red.lua:457`) y `SOLO_TRAS = 600` (`Red.lua:108`). Toxic nunca tocó
  «Llamar a la manada» ni «Cambiar de plano» (`leer_juego.txt` l. 87).
- **Impacto:** avisos que no llevan a nada; enseñan a ignorar a Alfa.
- **Solución actual y su límite:** ninguna puerta común; cada módulo decide solo.
- **Hipótesis de causa:** se probaron con dos personas con Alfa en el banco; el caso «nadie más» no tiene prueba.

### P3. Dos sugerencias seguidas para la misma misión de grupo
- **Proceso:** vas solo y tu paso vivo trae una misión de élite o de grupo.
- **Síntoma:** primero «X pide grupo — ¿La haces con tu manada o la saltas?» (`La haré` / `Saltarla`); al contestar «La haré»
  (que solo anota la respuesta) puede salir «X pide grupo — Mejor con la manada…» con «Llamar a la manada».
- **Evidencia:** `preguntaGrupo` (`Rastreador.lua:2590-2604`; «La haré» solo llama `Rs.ResponderGrupo`, l. 2601) va antes que
  `M.Grupo.Aviso` (`Rastreador.lua:2697-2699` y `2709`); `avisoElite` usa el mismo título `"%s pide grupo"`
  (`Grupo.lua:140`) y no mira la respuesta. Las dos leen la misma tabla de metas (`goals = metas` y `objetivos = metas`,
  `MotorPasos.lua:2404, 2415`). **Falta reproducirlo en el banco.**
- **Impacto:** dos clics para lo mismo; el texto habla de «tu manada» aunque no haya nadie.
- **Hipótesis de causa:** la pregunta (1.x, `behavior.groupQuests`) y el aviso de élite (1.2.9) nacieron por separado.

### P4. Lo del grupo solo habla si el compañero tiene Alfa
- **Proceso:** cazar en grupo con alguien que no usa Alfa.
- **Síntoma:** el recuadro no dice nada del compañero bajo el objetivo; la línea «Para Ana: le faltan 2» del botín no sale.
- **Evidencia:** `RG.TextoMeta` sale de `AlfaGrupo.Progreso` y devuelve `nil` sin esos datos (`RutaGrupo.lua:339-345`);
  `G.Necesitan` solo recorre `miembros`, que llena el mensaje de un Alfa (`Grupo.lua:832-850`, `miembroDe` l. 499-506).
  `IsUnitOnQuest` solo se usa en `Rutas/Grupo.lua:190-198`, `MapaGrupo.lua:94-95` y `Previas.lua:271-290`
  (`grep -rn IsUnitOnQuest src motor`).
- **Impacto:** con desconocidos (68 compañeros registrados) el recuadro del grupo está mudo.
- **Solución actual y su límite:** «Compartir» ya dice quién **no** la tiene (`avisoCompartir`, `Grupo.lua:279-292`); nadie dice
  quién **sí** la lleva ni qué botín le sirve.
- **Hipótesis de causa:** G4 (1.7.0) se hizo sobre el avance exacto que manda Alfa; el juego solo da «la lleva / no la lleva».

### P5. Lo que Alfa escribe cae en «General»
- **Proceso:** Toxic quiere pestañas por tipo (hermandad, grupo).
- **Síntoma:** las líneas de Alfa no tienen tipo de mensaje: ninguna casilla de una pestaña nueva las mueve.
- **Evidencia:** `B.Escribir` → `DEFAULT_CHAT_FRAME:AddMessage` (`motor/Alfa/Base/Varios.lua:24`); el eco del chat de misiones
  también (`PartyChat.lua:203-206`); 13 escrituras directas a `DEFAULT_CHAT_FRAME` en `src` y `motor`
  (`grep -rn DEFAULT_CHAT_FRAME --include=*.lua src motor`).
- **Impacto:** con una pestaña «Grupo», el avance de tus misiones (que va al chat del grupo) sale allí, pero tu eco y lo que Alfa
  dice del grupo se quedan en General.
- **Hipótesis de causa:** hasta hoy solo había una ventana que importara.

### P6. Tres voces sobre quién se conecta
- **Evidencia:** `Saludo.lua:4-9` (al entrar, quién de tu hermandad está y dónde); `Vigilar.lua:8-9` y `Vi.DecirYaConectados`
  (l. 200: al entrar, si alguien que vigilas ya estaba conectado); `Conexiones.lua` (enriquece la línea del juego).
- **Impacto (I):** con hermandad y un vigilado conectado, dos mensajes al entrar sobre la misma persona. Para Toxic hoy no pasa
  (`vigilados` 0, sin hermandad).

### P7. Quedó a medias
- **G7:** la sonda `GruposJuego.lua` (177 líneas) ya contestó «NO» (`leer_juego.txt` l. 68); la regla de la 1.7.0 era «Si T4
  dice que no, se quita» (`docs/notas-1.7.0/grupos.md`). Sigue en el código y en `/alfa confirmar`.
- **Ajuste muerto:** `party.waitForGroup` se declara en `Grupo.lua:93` y nadie lo lee (`grep -rn waitForGroup src motor tools`
  → solo esa línea y `fabrica.json`). No sale en la interfaz, así que `tools/ajustes_vivos.py` no lo ve.
- **Pregunta del grupo:** dice «con tu manada» aunque no exista (`Rastreador.lua:2600`).

### Qué hace ruido (resumen)
- Lo de la red sin red (P2).
- Dos sugerencias por la misma misión (P3).
- Al entrar: el saludo y «Ya andan conectados» (P6).
- El chat de misiones en el chat del grupo está apagado de fábrica (regla 3). Con él prendido junta los objetivos de una
  misión en 3 s y dice cada cosa una vez (`PartyChat.lua:23-29`): no es spam.

### Qué se pisa (resumen)
- El avance del grupo vive en cinco lugares: el panel del grupo (Toxic lo apagó), «Cazan contigo», `TextoMeta`, el mapa del
  grupo (lo apagó) y `RutaGrupo`.
- Para buscar grupo hay seis caminos, todos por la red: tablón, «Buscar quién la hace» / «Anunciar», citas, «¿Quién va?», el
  llamado y la pregunta del recuadro.
- Para susurros hay dos: el historial (`susurros`, apagado) y los pendientes (prendido).
- Para logros hay tres: los logros, la semana y las hazañas.

---

## 5. Restricciones (c)

| Restricción | Evidencia | Qué significa aquí |
|---|---|---|
| **Regla 3**: no dañar a otros ni saturar el chat. Nada escribe solo en canales públicos; el avance en el chat del grupo viene apagado (`party.chat`); los mensajes entre Alfas son de addon, con freno y nunca dentro de instancias. | `docs/REGLAS-BLIZZARD.md:9` | Todo lo que vaya a otros: o mensaje oculto con freno, o texto que **tú** envías (caja del chat abierta con `ChatFrameUtil.OpenChat`, como `Bu.EscribirEnChat`, `Buscador.lua:245-253`). |
| `SendChatMessage` es restringida y `RestrictedForMacroChatMessages`. | `ChatInfoDocumentation.lua` (copia `ref_ChatInfoDoc.lua`) | Alfa no puede «decir» nada por ti fuera de lo que ya hace PartyChat con tu permiso. |
| `SendAddonMessage`: `SecretArguments = NotAllowed`; resultados 3 `AddonMessageThrottle`, 5 `NotInGroup`, 7 `InvalidChannel`, 8 `ChannelThrottle`, 10 `NotInGuild`, 11 `AddOnMessageLockdown`, 12 `TargetOffline`; `AreOutgoingAddonChatMessagesRestricted` (por reino) e `InChatMessagingLockdown`. | `ChatInfoDocumentation.lua`; `ChatConstantsDocumentation.lua:147-166` | Alfa: 255 bytes por mensaje (`Red.lua:102`), 1 por segundo con ráfaga de 3 (`TOPE, RAFAGA`, l. 105), 3 frenos seguidos (`FRENO`, l. 106), nada en instancias (l. 167), nada con el chat bloqueado (l. 168-170), pausa en banda o en pelea con grupo/instancia (`N.SocialEnPausa`, `Alfa_Nucleo/Sistema.lua:139-145`). Quedan 12 letras libres (`docs/RED.md`). |
| **Canales ocultos por facción**: `AlfaJauriaH` y `AlfaJauriaA` (y el viejo). Horda y Alianza no se hablan por addon. | `Canal.lua:39-45`; `Marcador.lua:9-12` | Un filtro global quita del chat lo de ese canal (`Canal.lua:126-148`): una pestaña nueva tampoco lo enseña. **S:** el canal sí puede salir en la lista «Canales» de la configuración de la pestaña. |
| **Valores secretos**: en mazmorras y en pelea nombres y vida llegan secretos. Los filtros del chat del juego **no llaman** al de un addon si algún argumento es secreto. Las pestañas de susurro tienen nombre secreto. `IsUnitOnQuest`: `SecretArguments = AllowedWhenUntainted`. | `ChatFrameFilters.lua:37, 116`; `FloatingChatFrame.lua:72-74`; `QuestLogDocumentation.lua:1066-1068` | Lo que dependa de leer nombres en el chat no corre en mazmorras; Alfa (contaminado) nunca pasa secretos a funciones del juego (un `"party1"` no lo es). |
| Restringidas para el grupo: `DoReadyCheck`, `PromoteToLeader`, `ConvertToRaid`, `UninviteUnit`, `SetRaidTarget`, `C_FriendList.SendWho`. Sin restricción: `C_PartyInfo.InviteUnit`, `LeaveParty`. | `PartyInfoDocumentation.lua:134, 172, 357, 484, 507, 596`; `RaidMarkersDocumentation.lua:114`; `FriendListDocumentation.lua:330-332` | «¿Listos?», el mando y las marcas solo con botón seguro y tu clic. **No se puede saber si un compañero que no es amigo ni de tu hermandad está conectado** (sería `/who`). |
| Ventanas del chat: hasta 10 (`MaxChatWindows`), las reservadas por `GetNumReservedChatWindows`; `FCF_OpenNewWindow(name, noDefaultChannels)` mete SAY, YELL, GUILD, WHISPER, BN_WHISPER, PARTY, PARTY_LEADER y CHANNEL si no se le pide lo contrario; la caja para escribir corre comandos seguros. | `ChatConstantsDocumentation.lua:214`; `ChatInfoDocumentation.lua:275`; `FloatingChatFrame.lua:706-756`; `ChatFrameEditBox.lua` (`hash_SecureCmdList`) | Para el equipo de pestañas: que Alfa llame `FCF_*` puede contaminar el chat (**S**, probar en el juego); solo con tu clic y fuera de pelea. |
| El banco no simula el chat de verdad: ChatFrame1..10 con pestaña, fondo y caja, sin `FCF_*` ni grupos de mensajes; `C_ChatInfo` solo trae lo de mensajes de addon. | `tools/banco/api.lua:678, 683-701` | Todo lo de pestañas (y S5) necesita ampliar el banco **antes**, para que la prueba falle con el código viejo. |
| Combate: nada pesado, ningún marco seguro movido, ninguna capa que atrape clics. | CLAUDE.md del proyecto; `N.FueraDeCombate` | Las listas de gente (S3/S4) se arman fuera de pelea; el cuadro (S6) solo busca en una tabla. |

---

## 6. Candidatos (d)

Orden sugerido: S2, S9, S1, S5, S6, S7, S8 (bajo riesgo, se sienten), luego S3, S4 y S10. Ninguno agrega una entrada al menú
ni una ventana nueva. Todos comprobados como **no hechos** en el código (la evidencia lo dice en cada uno).

### S1. Tu grupo en tu misión, aunque no tenga Alfa (recuadro y botín)
- **Para el jugador:** bajo el objetivo, «También la lleva Ana»; y en el botín de misión, «Ana lleva “X”: puede necesitarlo».
  Con Alfa en el otro sigue la cuenta exacta de hoy («Ana 3/10»).
- **H:** `TextoMeta` devuelve `nil` sin datos de Alfa (`RutaGrupo.lua:339-345`); `G.Necesitan` solo mira a quien mandó mensaje
  de Alfa (`Grupo.lua:832-850`); `IsUnitOnQuest` existe y no es restringida (`QuestLogDocumentation.lua:1066-1079`) y ya se usa
  para «Compartir» (`Rutas/Grupo.lua:190-198`). `AD.PideObjeto(item)` da qué misiones piden un objeto
  (`Alfa_Nucleo/DatosPropios.lua:1687`). 68 compañeros registrados.
- **I:** lo más útil del grupo (con quién la haces) solo existe si el otro tiene Alfa; el juego ya da la mitad.
- **KPI:** líneas sobre compañeros bajo un objetivo compartido con alguien sin Alfa. **Base:** 0 (por código; escena del banco
  con `party1` sin Alfa). **Meta:** 1 línea cuando el juego contesta, 0 cuando no (nada inventado). Botín: 0 → 1 línea.
- **Archivos:** `src/Alfa_Rutas/RutaGrupo.lua` (`TextoMeta` con respaldo), `src/Alfa_Manada/Grupo.lua` (`Necesitan` con
  respaldo), una sonda en `/alfa confirmar` (`N.PorProbar`), prueba `prueba_177_grupo_sin_alfa.lua`.
- **Esfuerzo:** M · **Riesgo:** medio.
- **Korzybski:** el banco dirá lo que le digamos; si `IsUnitOnQuest` funciona en Forever solo lo dice el juego (Previas ya se
  cuida de que «diga que sí a todo», l. 287).
- **Feynman:** H: la función existe y Alfa ya la usa; S: que conteste bien para compañeros en Forever.
- **Marks:** y luego, con la línea hay razón para «Compartir» o para esperar; ojo con el renglón extra en un recuadro que debe
  ser simple: va en el lugar que ya tiene `TextoMeta`.
- **Munger:** fallaría si dice «la lleva» a todos; guardia: si contesta sí para todas las misiones de prueba, se calla
  (como `Previas.lua:287`).
- **Buffett:** dentro del círculo: misma API, mismo lugar del recuadro, mismo estilo que G4.

### S2. Una sola pregunta para la misión de grupo, y que cumpla
- **Para el jugador:** una sola sugerencia: «X pide grupo — ¿La haces en grupo o la saltas?», con «Buscar compañía» (S3, o el
  llamado si de verdad hay alguien en la red) y «Saltarla».
- **H:** P3 (dos sugerencias con el mismo título, `Rastreador.lua:2590-2604, 2697-2709`; `Grupo.lua:133-155`); el texto
  «¿La haces con tu manada o la saltas?» (`Rastreador.lua:2600`).
- **I:** el jugador contesta dos veces lo mismo y la segunda promete algo que no llega.
- **KPI:** sugerencias seguidas para una misma misión de grupo yendo solo. **Base:** 2 (código; confirmar con una escena que
  falle con el código de hoy). **Meta:** 1.
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua` (`preguntaGrupo`), `src/Alfa_Rutas/Grupo.lua` (`avisoElite` calla si ya
  preguntaste), textos en `textos/`.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Korzybski:** que salgan seguidas lo dice el código, no el juego: la escena tiene que verlo.
- **Feynman:** H: las dos piezas y su orden; S: cuántas veces le pasa a un jugador real.
- **Marks:** y luego, menos clics y un texto honesto; al juntar, no perder el «Entendido» que guarda la respuesta por sesión.
- **Munger:** fallaría si al quitar el aviso de élite se pierde el de «misión de élite» (no de grupo); se queda para élite sola.
- **Buffett:** es código del recuadro que conocemos bien (1.7.0-1.7.6).

### S3. Buscar compañía con lo que el juego sabe
- **Para el jugador:** «¿Quién puede ayudarte?»: tus amigos y tu hermandad conectados, primero los de tu zona y nivel (±5), con
  «Susurrar» (abre tu caja con su nombre: tú escribes y envías) e «Invitar»; al final «Escribir en el chat» (el mensaje queda
  en tu caja, tú das Intro). Lo usan S2 y «¿Quién va?» de las mazmorras.
- **H:** `QuienVa` solo mira usuarios de Alfa (`QuienVa.lua:3-7, 62-66`); `Gente.lua:1-3` deja fuera amigos y hermandad; el
  buscador del juego no arma grupos por misión (G7: `leer_juego.txt` l. 68). Los datos sí existen: `C_FriendList.GetFriendInfoByIndex`
  trae `connected`, `level`, `area`, `afk`, `dnd` (`FriendListDocumentation.lua:649-662`); `GetGuildRosterInfo` (global vieja,
  ya usada en `Saludo.lua:38`, `Conexiones.lua:95`, `Vigilar.lua:187`, `Censo.lua:312`) trae nivel, zona y conectado.
  `InviteUnit` no es restringida (`PartyInfoDocumentation.lua:357`).
- **I:** «pedir ayuda» hoy solo funciona entre usuarios de Alfa; los amigos y la hermandad son la red que el jugador ya tiene.
- **KPI:** personas que Alfa puede ofrecer para una misión de grupo sin nadie con Alfa. **Base:** 0. **Meta:** todos los amigos y
  miembros de hermandad conectados a ±5 niveles (escena con 3 amigos y 10 de hermandad). Clics para invitar a alguien de tu
  hermandad de tu nivel: **base** por medir en el juego (ventana de hermandad, buscar, clic derecho, invitar) → **meta** 2.
- **Archivos:** uno nuevo `src/Alfa_Manada/Disponibles.lua` (una sola lista, la usan todos), `QuienVa.lua`, `Rastreador.lua`
  (botón de S2), prueba nueva.
- **Esfuerzo:** M · **Riesgo:** medio (bajo en código, medio en territorio).
- **Korzybski:** la lista de la hermandad del juego llega tarde (`C_GuildInfo.GuildRoster` la pide); el banco no lo imita solo.
- **Feynman:** H: los campos de `FriendInfo`; S: que `GetGuildRosterInfo` (sin documentar) dé zona y nivel en Forever.
- **Marks:** y luego, si la lista sale vacía (Toxic hoy: sin hermandad), debe decirlo una vez y ofrecer «Escribir en el chat».
- **Munger:** fallaría si invita a alguien en otra punta del mundo o en una mazmorra; se ordena por zona y se marca «ocupado»
  (`afk`/`dnd`).
- **Buffett:** sabemos leer estas listas (cuatro módulos ya lo hacen); no sabemos cómo se siente en una hermandad grande: probar
  con una.

### S4. «Tu gente» en Mi manada: lo del juego primero
- **Para el jugador:** arriba de «Mi manada»: tu grupo (como hoy), amigos y hermandad conectados (S3) y con quién cazaste
  hace poco, cada uno con Seguir/Susurrar/Invitar. Lo de la red, plegado en una línea honesta mientras nadie más use Alfa
  cerca («Cuando alguien de tu gente use Alfa, aquí verás…»).
- **H:** P1 (12 botones sin tocar, `censo` 0, «Seguir» sí); `Gente.lua:1-3`; la portada de la página (`Pagina.lua:4-20`).
- **I:** la página promete una manada que el jugador no tiene y esconde la que sí tiene.
- **KPI:** botones de «Mi manada» sin tocar en 3 días de juego. **Base:** 12 (`leer_juego.txt` l. 84). **Meta:** ≤ 6, medido
  con `N.Uso` después de jugarla. Secciones vacías a la vista sin red: base por medir en el banco → 0.
- **Archivos:** `src/Alfa_Manada/Pagina.lua`, `Gente.lua`, `Disponibles.lua` (S3), `prueba_botones` y `prueba_letras`.
- **Esfuerzo:** M · **Riesgo:** medio (página grande: 2316 líneas).
- **Korzybski:** 7 aperturas en 3 días es poco para decidir (`leer_juego.txt` lo advierte: «Con menos de 7 no alcanza»).
- **Feynman:** H: qué se tocó; I: por qué no se tocó lo demás.
- **Marks:** y luego, si aparecen nombres de su hermandad la página se vuelve útil también para quien no es del clan; cuidar
  que no crezca (menos es más).
- **Munger:** fallaría si se arma en pelea o con 500 de hermandad de golpe: armar por partes (`N.EnPedazos`), con tope.
- **Buffett:** la página y el Kit son nuestros; el riesgo es de tamaño, no de saber.

### S5. Lo del grupo, en la pestaña del grupo (con el equipo de pestañas)
- **Para el jugador:** si tiene una pestaña que muestra el chat del grupo, el eco de sus misiones y lo que Alfa dice del grupo
  salen ahí, no en General.
- **H:** P5 (`PartyChat.lua:203-206`; `Base/Varios.lua:24`; 13 escrituras directas). Cada ventana sabe qué grupos muestra
  (`messageTypeList`, que `FCF_RestoreChatsToFrame` recorre en `FloatingChatFrame.lua:1800-1804`).
- **I:** sin esto, la pestaña «Grupo» que pidió Toxic se ve incompleta.
- **KPI:** líneas de Alfa sobre el grupo que caen fuera de la pestaña «Grupo» cuando existe. **Base:** 100 % (todas a
  `DEFAULT_CHAT_FRAME`). **Meta:** 0 %.
- **Archivos:** `motor/Alfa/Quests/PartyChat.lua` (`aTuChat`), un `B.EscribirGrupo` en `motor/Alfa/Base/Varios.lua`;
  ampliar `tools/banco/api.lua` (grupos de mensajes por ventana) **antes** de la prueba.
- **Esfuerzo:** S · **Riesgo:** bajo (`AddMessage` en otra ventana no contamina).
- **Korzybski:** el banco hoy no sabe qué muestra cada ventana: sin ampliarlo, la prueba pasaría por nada.
- **Feynman:** H: a dónde escribe hoy; S: que Toxic quiera el eco en «Grupo» y no en General.
- **Marks:** y luego, si mañana hay pestaña «Alfa», la misma pieza decide a dónde va cada línea.
- **Munger:** fallaría si la pestaña del grupo está cerrada u oculta: entonces, General.
- **Buffett:** es una línea de código conocida; lo nuevo es el banco.

### S6. «Cazaron juntos», en el cuadro del jugador
- **Para el jugador:** al pasar el ratón sobre alguien con quien ya cazaste: «Cazaron juntos hace 2 días · 3 veces» (y tus
  estrellas o tu nota).
- **H:** `Companeros.lua` solo lo recuerda al invitarte y en `/alfa companeros` (cabecera l. 1-29); no registra líneas de
  cuadro (`grep -rn N.LineasUnidad src` no lo lista); 68 registros en lo guardado.
- **I:** Alfa sabe algo social valioso y casi nunca lo enseña.
- **KPI:** lugares donde se ve que ya cazaste con alguien sin abrir nada. **Base:** 1 (el aviso al invitarte). **Meta:** 2 (+
  cuadro), dentro del tope de 2 líneas de Alfa (`B.ORDEN_GLOBO`, `motor/Alfa/Base/Ganchos.lua:104-109`).
- **Archivos:** `src/Alfa_Manada/Companeros.lua` (`N.LineasUnidad`), `motor/Alfa/Base/Ganchos.lua` (lugar en `ORDEN_GLOBO`),
  prueba.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Korzybski:** en mazmorras el nombre puede ser secreto: ahí no sale (y el banco debe probarlo con nombre secreto).
- **Feynman:** H: el dato existe; I: que se sienta social.
- **Marks:** y luego, compite por las 2 líneas con insignias y guaridas: va después de ellas.
- **Munger:** fallaría si busca en una tabla grande en pelea: es una búsqueda por clave.
- **Buffett:** registrar una línea de cuadro es rutina en Alfa (8 módulos lo hacen).

### S7. Una sola voz al entrar sobre quién anda conectado
- **Para el jugador:** un mensaje al entrar: «En tu hermandad: Ana (Elwynn), Leo… · ★ Beto, a quien esperabas».
- **H:** P6 (`Saludo.lua:4-9`; `Vigilar.lua:8-9, 200`).
- **I:** dos avisos de lo mismo al entrar.
- **KPI:** mensajes al entrar sobre gente conectada, con hermandad y un vigilado conectado. **Base:** 2. **Meta:** 1.
- **Archivos:** `src/Alfa_Manada/Saludo.lua`, `Vigilar.lua`, prueba.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Korzybski:** la lista de la hermandad llega unos segundos después de entrar; los dos ya esperan (`ESPERA`).
- **Feynman:** H: los dos dicen algo al entrar; S: cuántos jugadores tienen ambos a la vez.
- **Marks:** y luego, menos ruido en la entrada en silencio (`N.Entrando`).
- **Munger:** fallaría si el vigilado no es de la hermandad: entonces va solo, como hoy.
- **Buffett:** conocido.

### S8. Quitar lo que ya contestó o nadie lee
- **Para el jugador:** nada visible; menos trabajo de fondo y una lista de `/alfa confirmar` más corta.
- **H:** P7 (G7 en «NO», `leer_juego.txt` l. 68; `docs/notas-1.7.0/grupos.md`: «Si T4 dice que no, se quita»; `party.waitForGroup`
  sin lector, `Grupo.lua:93`).
- **KPI:** sondas contestadas «NO» que siguen corriendo: 1 → 0; ajustes de fábrica de `party.*` sin lector: 1 → 0; líneas:
  −177 (`GruposJuego.lua`).
- **Archivos:** `src/Alfa_Manada/GruposJuego.lua` (fuera del `.toc`), su registro en `/alfa confirmar`, `Grupo.lua:93`,
  `tools/fabrica.py --aceptar` con razón en `fabrica_quitadas.json`.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Korzybski:** el «NO» se midió con 15 misiones de un guerrero 37; con más niveles podría cambiar (S: poco probable).
- **Feynman:** H: el NO está guardado; I: ya no hay pregunta abierta.
- **Marks:** y luego, `gruposJuego` (9 entradas) queda en lo guardado: limpiarlo con la migración de datos muertos.
- **Munger:** fallaría si algo más lee `GruposJuego`: revisar con `grep` antes.
- **Buffett:** conocido.

### S9. Lo que pide la red, solo si alguien contesta
- **Para el jugador:** «Llamar a la manada», «Cambiar de plano» y «Preguntar a la manada» solo salen si Alfa oyó a alguien de la
  red hace poco; si no, el aviso de «lleno» se queda en información y el de élite usa S3.
- **H:** P2 (`Grupo.lua:113-118, 144-149`; `Llamado.lua:61-74`; `Plano.lua:146-151, 208-216`; `R.UltimoOido()`,
  `Red.lua:457`).
- **I:** ofrecer algo que no puede pasar es ruido y enseña a ignorar a Alfa.
- **KPI:** ofertas que dependen de la red mostradas sin nadie oído en 10 min. **Base:** 3 tipos (llamar, cambiar de plano,
  preguntar). **Meta:** 0.
- **Archivos:** `src/Alfa_Manada/Red.lua` (`R.HayQuien()`), `Llamado.lua`, `Plano.lua`, `src/Alfa_Rutas/Grupo.lua`
  (`Gr.PuedeLlamar`), prueba.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Korzybski:** «oír a alguien» en la red no es «alguien cerca de ti»: la puerta mira la zona si se sabe.
- **Feynman:** H: la red ya mide su silencio; I: 10 min es buen umbral (de `SOLO_TRAS`).
- **Marks:** y luego, cuando el clan sí use Alfa, todo vuelve a salir sin tocar nada.
- **Munger:** fallaría si la red tarda en oír a alguien recién llegado: el umbral se mide desde el último oído, no desde entrar.
- **Buffett:** conocido.

### S10. Pídesela, aunque no tenga Alfa
- **Para el jugador:** si alguien del grupo lleva una misión de tu guía que tú todavía no tienes, el recuadro lo dice una vez
  con «Pídesela»: abre tu caja del chat del grupo con «¿Me compartes “X”?» y tú das Intro.
- **H:** «Pedírselas» va por `3P` y solo llega a otro Alfa (`RutaGrupo.lua:444-456, 458`); «Misiones de tu grupo» sale solo de
  `RutaGrupo` (`Previas.lua:148-167`) y nunca se tocó (`leer_juego.txt` l. 91); abrir la caja con texto ya existe
  (`Buscador.lua:245-253`).
- **I:** el caso más común en grupo con desconocidos (que te compartan la misión) no tiene ayuda.
- **KPI:** misiones de tu guía que lleva un compañero sin Alfa y que Alfa te dice. **Base:** 0. **Meta:** todas las de tus
  próximos 3 pasos (escena del banco).
- **Archivos:** `src/Alfa_Rutas/RutaGrupo.lua` (respaldo con `IsUnitOnQuest` sobre los próximos pasos, `AlfaGuia.Proximos`),
  `Grupo.lua` (`Gr.Aviso`), prueba.
- **Esfuerzo:** M · **Riesgo:** medio (mismo territorio que S1).
- **Korzybski:** depende de la misma sonda que S1.
- **Feynman:** H: la caja con texto y el `3P` existen; S: que el compañero lea el chat del grupo.
- **Marks:** y luego, menos «¿me la pasas?» escrito a mano; cuidar que no salga más de una vez por misión y sesión.
- **Munger:** fallaría si la misión no se puede compartir: el juego lo dice y Previas ya oye ese mensaje
  (`docs/notas-1.7.1/jugada-1.md`).
- **Buffett:** conocido; el riesgo está en el juego, no en el código.

---

## 7. Qué quitaría o juntaría (menos es más)

| Qué | Cómo | Por qué (evidencia) |
|---|---|---|
| Sonda G7 (`GruposJuego.lua`) | Quitar (S8) | Contestada «NO» (`leer_juego.txt` l. 68). |
| `party.waitForGroup` | Quitar (S8) | Nadie lo lee (`Grupo.lua:93`). |
| Pregunta del grupo + aviso de élite | Juntar en una (S2) | Mismo título, mismo momento (P3). |
| «Llamar a la manada», «Cambiar de plano», «Preguntar a la manada» sin red | Esconder sin red (S9) | P2. |
| Saludo + «Ya andan conectados» | Una voz (S7) | P6. |
| Quién lleva qué en el grupo | Una sola fuente para recuadro, botín, mapa y «Misiones de tu grupo»: Alfa si hay, si no el juego (S1/S10) | Hoy son cinco lugares (sección 4). |
| Panel del grupo de Alfa (`GrupoPanel.lua`) | **Preguntar a Toxic**: lo apagó (`party.panel = false`); si el equipo de los cuadritos rehace los marcos del grupo, el panel sobra | `ajustes_social.py`; `docs/notas-1.5.6/analisis-combate-social.md` (C13). |
| «¿Todos listos?» y marcas | **No agregar más**: el juego trae su administrador de banda (`Blizzard_CompactRaidFrames/Mainline/Blizzard_CompactRaidFrameManager.lua` en `ui-code-list.txt`) y Alfa ya tiene marcas antes del jefe (`AntesDelJefe.lua`) y el mando en «Cazan contigo» | S: que el administrador salga en un grupo de 5 en Forever. |
| 46 interruptores de «Mi manada» | Con S4, los de la red quedan dentro de lo plegado; no crear ajustes nuevos | `grep -c 'interruptor("' Pagina.lua` → 46. |

---

## 8. Para los otros equipos (pedidos 2, 3 y 4)

- **Pestañas (pedido 2):**
  - Toxic ya hizo «Clan» y «Hermandad» y las cerró (sección 3).
  - Lo de Alfa no tiene tipo de mensaje (P5 y S5).
  - Una pestaña con un solo grupo hace que la caja escriba a ese chat (`GetDefaultChatTarget`): útil en «Hermandad» y en «Grupo».
  - El juego hace parpadear la pestaña de los susurros que no estás viendo (`ChatFrameUtil.FlashTabIfNotShown`,
    `ChatFrameUtil.lua:1064-1074`). Una pestaña «Grupo» sin WHISPER no pierde susurros.
  - Las pestañas de susurro tienen nombre secreto (`FloatingChatFrame.lua:72-74`).
  - El canal oculto de la red podría salir en la lista de canales de la configuración (S).
  - El banco no sabe de `FCF_*`: ampliarlo primero.
- **Cuadritos (pedido 3):** si se le da a cada miembro un color o una marca propia, conviene que sea **el mismo** en el chat,
  en el recuadro (`TextoMeta`, S1) y en el mapa del grupo. En mazmorras los filtros de nombres del chat no corren con nombres
  secretos (`ChatFrameFilters.lua:37`): ahí el chat no podría seguir el color.
- **Ícono del objeto que inicia misiones (pedido 4):** nada de esta área; solo no sumar nada flotante al recuadro (S1 usa el
  renglón que ya existe).

---

## 9. Pruebas

| Qué | Dónde | Cómo |
|---|---|---|
| P3/S2: dos sugerencias seguidas para la misma misión de grupo | banco | Escena: solo, paso vivo con meta `grupo = { kind = "group" }`; contar sugerencias distintas tras «La haré». Debe dar 2 con el código de hoy (falla) y 1 con el arreglo. |
| P2/S9: ofertas de la red sin red | banco | `R.UltimoOido()` > 600 s; forzar «lleno» (`Pl.NodoPerdido` y placas) y una misión de élite: hoy salen «Cambiar de plano» y «Llamar a la manada» (falla); meta 0. Con un lobo oído hace 1 min, salen. |
| S1: compañero sin Alfa | ambos | Banco: `party1` sin mensajes de Alfa y `C_QuestLog.IsUnitOnQuest` simulado → `TextoMeta` con «También la lleva». Juego: sonda en `/alfa confirmar` («¿El juego sabe qué misiones lleva tu grupo?») con un compañero que diga cuáles lleva. |
| S1: el juego «dice que sí a todo» | banco | Simular `IsUnitOnQuest` que siempre da `true`: Alfa debe callarse. |
| S5: eco en la pestaña del grupo | ambos | Banco ampliado: ChatFrame3 con el grupo PARTY → el eco de PartyChat cae ahí y no en ChatFrame1. Juego: con la pestaña «Grupo» creada, completar un objetivo en grupo. |
| S6: línea del cuadro | banco | Compañero registrado → 1 línea; nombre secreto → 0; con insignia y guarida, tope de 2 respetado (`B.ORDEN_GLOBO`). |
| S7: una voz al entrar | banco | Hermandad simulada con 3 conectados, uno vigilado; `BANCO_ENTRADA`: 1 mensaje (hoy 2). |
| S3/S4: listas del juego | ambos | Banco: `C_FriendList` y `GetGuildRosterInfo` simulados (3 amigos, 10 de hermandad, niveles y zonas). Juego: que nivel, zona y «conectado» coincidan con la ventana de amigos y de hermandad. |
| S8: nada más usa `GruposJuego` | banco | `grep` + `prueba.py` completa sin el archivo en el `.toc`. |

---

## 10. Supuestos

- `C_QuestLog.IsUnitOnQuest` contesta bien en Forever para compañeros de grupo (no hay prueba en el juego; `Previas.lua:287` se
  cuida de que «diga que sí a todo»).
- `GetGuildRosterInfo` (global sin documentar) da nivel, zona y conectado en Forever; Alfa la usa en 4 archivos y no hay error
  registrado, pero tampoco una sonda que lo confirme.
- El personaje que más juega Toxic no está en una hermandad (lo guardado del 13/12); puede jugar otros sin Alfa.
- El compañero con quien jugó el 11/12 traía Alfa (`partySyncTold = true` lo dice de alguna vez, no de esa).
- Por qué Toxic cerró sus pestañas «Clan» y «Hermandad»: no se sabe.
- `Blizzard_CompactRaidFrameManager` sale para el líder de un grupo de 5 en Forever con «¿Listos?» y marcas.
- Que Alfa llame `FCF_OpenNewWindow` contamine la caja del chat: riesgo leído del código del juego, no visto.

## 11. Dudas para Toxic

1. ¿Juegas en una hermandad (con otro personaje) o tienes amigos en tu lista con quienes cazas? De eso depende cuánto valen S3 y
   S4.
2. El compañero con quien jugaste la 1.7.1, ¿traía Alfa?
3. El panel del grupo de Alfa (lo apagaste): si los cuadritos del grupo se rehacen, ¿lo quitamos?
4. «Llamar a la manada» y «Cambiar de plano» cuando nadie más usa Alfa cerca: ¿que no salgan, o que digan una vez «nadie con
   Alfa cerca»?
5. Las pestañas «Clan» y «Hermandad» que hiciste: ¿qué te faltó para dejarlas?
6. Lo que Alfa escribe (avance de misiones, avisos): ¿en General o en la pestaña «Grupo»?

## 12. Opciones del área

| Opción | Qué | Pros | Contras | Riesgo |
|---|---|---|---|---|
| A. Lo que el juego ya sabe | S1, S2, S5, S6, S7, S8, S9 (+S10) | Se siente con cualquiera; casi todo S; menos ruido; nada en el menú | La parte de `IsUnitOnQuest` depende del juego | Bajo-medio |
| B. Tu gente | S3 + S4 | La página social por fin sirve sin el clan | M y M; vale poco si Toxic no tiene hermandad ni amigos activos | Medio |
| C. Más red | Funciones nuevas entre usuarios de Alfa | Lo que el clan pidió antes | Con `censo` 0 no se siente; más mensajes | Alto (no recomendada) |

**Recomendación:** A completa (empezando por S2, S9 y S8, que son S y limpian), S5 junto con el equipo de pestañas, y B solo
si Toxic contesta que sí a la duda 1. Nada de red nueva en la 1.7.7.
