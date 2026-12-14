# Seguir misiones (pedido 1): análisis para la 1.7.7

**Fecha:** 13/12/2026.

**Área:** el recuadro de la derecha (`src/Alfa_Rutas/Rastreador.lua`) y la misión que eliges (`Seguida.lua`). También la guía (`MotorPasos.lua`, `MotorFlecha.lua`, `AlDia.lua`, `Ajustar.lua`, `Hacer.lua`) y cómo se nota el avance. Sigue por «lista para entregar», entregar y lo que sigue. Por último, jugar misiones en grupo.

**Cómo se hizo:** solo lectura.
- No se corrió build, prueba, escena ni instalar. Nada se escribió en el repo ni en el juego.
- Lo del juego sale de dos lecturas:
  - `python -I tools/leer_juego.py --detalle`, de solo lectura. Su salida está en `leer_juego_4.txt`, en esta misma carpeta.
  - Una búsqueda de solo lectura en el archivo guardado de Alfa (`SavedVariables/Alfa.lua`, guardado el 13/12 a las 04:23).
- No se anotan nombres de personaje, cuenta ni reino.

**Cómo se lee:**
- **H** es un hecho con evidencia (`ruta:línea`, o un comando y lo que dijo).
- **I** es una interpretación.
- Lo que no se pudo comprobar está en «Supuestos».

---

## 0. En corto

1. **La cuenta del recuadro nunca se ha medido en el juego.**
   - Por el código, del bicho a la cuenta visible deberían pasar unos 0,25 a 0,35 s (I).
   - La única comprobación que existe es un texto manual de la 1.4.5: «la cuenta sube en unos 3 s» (`Rastreador.lua:4507-4512`).
   - `/alfa confirmar` pregunta 11 cosas y ninguna es del recuadro (`leer_juego_4.txt:67-73`).
2. **Hoy estorban más los choques de ajustes y las voces dobles que la velocidad:**
   - **(a) La vista amplia no puede salir.** «Mostrar más en el seguimiento» no hace nada si «Modo compacto» está prendido. La configuración guardada de Toxic tiene las dos cosas.
   - **(b) En una mazmorra, con su configuración, no hay ninguna lista de misiones a la vista.** Alfa esconde su recuadro adentro y Comodidades esconde el seguimiento del juego.
   - **(c) Desde el nivel 5, «Lista para entregar» sale dos veces:** una línea en tu chat y un aviso.
   - **(d) Al entregar la misión que elegiste, la historia se corta.** Alfa vuelve a la guía aunque la siguiente de la cadena te la den ahí mismo. Elegir misiones es como más sigue Toxic: 18 clics en renglones de «Mis misiones» en 3 días.
3. **Fluidez.** El recuadro se repinta entero más de lo necesario:
   - dos veces cada vez que pasas el ratón;
   - una vez por segundo mientras llevas una misión con tiempo;
   - probablemente dos veces cuando cambia el paso.

   Además, el registro se lee entero por lo menos tres veces en cada ráfaga: Diario, MisionesTiempo (sin espera) y PartyChat.
4. **Grupo.** Lo básico ya existe: las cuentas de quien tiene Alfa bajo cada meta, y «X no tiene…» con «Compartir». Falta lo siguiente:
   - ver a quien **no** usa Alfa cuando sí lleva la misión;
   - que «Tu ruta» piense en el grupo. Es el punto 22 de la 1.7.2 y no tiene el sí de Toxic.
5. **Propuesta:** 10 candidatos. Siete son de esfuerzo S y riesgo bajo.
   - Recomiendo la **opción B**: arreglar, medir, fluidez y la cadena.
   - El punto 22 queda para cuando Toxic dé su sí.

---

## 1. El flujo de punta a punta

| Etapa | Qué pasa (dónde) | Espera o costo conocido |
|---|---|---|
| **Aceptar** | `QUEST_ACCEPTED` → `N.UnaSiNo("nucleo.diario", 0.2, N.RevisarDiario)` (`src/Alfa_Nucleo/Diario.lua`). `leerFirma` recorre el registro (`GetInfo`, `IsComplete`, `IsFailed`, `GetQuestObjectives` por misión). Si la firma cambió, llama a los **20** oyentes de `N.AlDiario` en el mismo cuadro, cada uno en `pcall`. Aparte, `MisionesTiempo` lee al instante (`MisionesTiempo.lua:236-243`) y `Rutas/Diario.lua` revisa si el registro va lleno a 1 s. | 0,2 s de espera. El costo de `leerFirma` no está medido aparte. |
| **Sale en el recuadro** | Oyente `rastreador` (`Rastreador.lua:4438`) → `luego()` → `N.Despues(0.05, pintarTanda)` (`:4213-4226`) → `Rs.Pintar()` → `pintarTodo` lo repinta **todo** (`:3768-3976`). `G.Vista(i)` llama a `P.Evaluar()` (`MotorPasos.lua:2240-2244`), que solo trabaja si alguien la pidió (`sucio`). | «Revisar tu guía» = 95 535 instrucciones, 0,43–0,70 ms en el banco; tope de 98 000 en `serie150_rendimiento` (`docs/notas-1.7.1/ligera.md`). Los **ms por pintada del recuadro no están medidos**: `tools/banco/medir_rastreador.lua` mide KB, no tiempo. |
| **Avanza** (matas o juntas) | En una ráfaga de `QUEST_LOG_UPDATE` el Diario espera 0,2 s y la firma cambia. En paralelo:<br>• El recuadro se pinta una vez si solo cambió la cuenta. `ALFA_GUIA_AVANCE` solo sale si cambia el estado de un paso (`MotorPasos.lua:1120-1134`).<br>• `P.Flecha()` corre porque cambió la firma del diario; es barato si el lugar es el mismo (`MotorFlecha.lua:117-124`).<br>• `PartyChat` hace **su propia lectura** del registro con sus objetivos (`PartyChat.lua:345-361`, a los 0,5 s) y junta 3 s antes de escribir «Nombre 3/10».<br>• `MisionesTiempo` vuelve a leer todo el registro **en cada evento** (`MisionesTiempo.lua:244-246`). | Del evento a la cuenta visible, unos 0,25 s por el código (I, sin medir). En el chat, a los 3,5 s o más. |
| **Lista para entregar** | La meta queda hecha → `P.Evaluar` emite `ALFA_GUIA_PASO` → otra pintada, y la flecha va a quien la recibe. Además salen dos voces:<br>• `PartyChat`: «X está lista para entregar» en tu chat si vas solo. Antes del nivel 5 sale una sola vez (`Cg.ListaDeMas`, `PartyChat.lua:248-257`; `NOVATO = 5`, `:60`).<br>• `ListaAviso`: el aviso «¡Lista para entregar!» para misiones fuera de tu ruta, a los 0,8 s (`ListaAviso.lua:43-44`, `:65`, `:92-93`, `:127`). | Dos voces desde el nivel 5 (ver P6). |
| **Entregar** | `Comodidades/Misiones.lua` entrega sola si la guía la quiere (`behavior.autoTurnin`); `Recompensas.lua` elige o se la pone. `QUEST_TURNED_IN` dispara varias cosas:<br>• `N.Cliente.Entregadas` la cuenta al instante (1.7.0);<br>• `MotorFlecha` relee ya, y otra vez a los 2 s y a los 6 s (`MotorFlecha.lua:559-571`);<br>• `Seguida` revisa a los 0,05 s y la quita (`Seguida.lua:134-145`);<br>• `PartyChat` dice «¡Misión completada!»;<br>• Lya da su saltito (`Lya/Dia.lua:187-193`). | Lo entregado se limpia en menos de 1 s (`docs/notas-1.7.0/ruta-y-recuadro.md`). |
| **Lo que sigue** | `ALFA_GUIA_PASO` → la flecha pide camino (`V.PedirCamino`: 3 ms por cuadro, 1 ms en pelea). `Ajustar.lua` reacomoda «Tu ruta» solo si ahorra 45 s. `Hacer.lua` «mirar» corre en el fondo cuando una página lo pide (`H.Listas`, `H.Oro`, `H.Misiones` → `pedirMirada`, `Hacer.lua:219-230`; vale 90 s, `:47`). Si seguías una misión elegida, **vuelves a la guía de antes sin ofrecer la siguiente de su historia** (`Seguida.lua:82-101`). | «hacer:mirar», el trabajo de fondo más largo: **16,0 ms en el juego** con la 1.7.2 (`leer_juego_4.txt:69`). En el banco bajó de 10–16 a 5–6,6 ms en la 1.7.3, **sin confirmar en el juego**: la 1.7.5 se jugó 1 minuto (`leer_juego_4.txt:36`). |

### Números que ya hay y lo que falta medir

| Qué | Número | Dónde se midió | Fuente |
|---|---|---|---|
| Revisar tu guía (`P.Evaluar` completa) | 95 535 instrucciones; 0,43–0,70 ms | banco | `docs/notas-1.7.1/ligera.md` |
| Primera entrada, peor cuadro (el recuadro se arma en 3 cuadros) | 49,8–75,9 → 21,0–22,4 ms | banco | `docs/notas-1.7.1/ligera.md:93-96` |
| Trabajo de fondo «hacer:mirar» | 16,0 ms (la lista dice «NO», tope de 8 ms) | juego, 1.7.2 | `leer_juego_4.txt:69` |
| 1.7.5 en el juego | 0 tirones ≥ 25 ms; fondo 8,2 ms; **1 min** de juego | juego | `leer_juego_4.txt:22-24, 36` |
| Partida al azar, lecturas | 2 222 → 103; 4 181 acciones, 0 errores | banco | `docs/notas-1.7.0/ruta-y-recuadro.md` |
| Del bicho a la cuenta en el recuadro | **sin medir** | — | — |
| Pintadas del recuadro por cambio, por pasada del ratón y por segundo con misión con tiempo | **sin medir** | — | — |
| ms por pintada del recuadro | **sin medir** | — | `medir_rastreador.lua` solo mide KB |

---

## 2. Hechos (H)

| # | Hecho | Evidencia |
|---|---|---|
| H1 | La vista compacta gana si `ui.compact` es verdadero, sin importar `rutas.seguimientoCompleto`: `return N.Ajuste(M.ID .. ".seguimientoCompleto") ~= true or N.Ajuste("ui.compact") == true`. | `src/Alfa_Rutas/Rastreador.lua:248-251` |
| H2 | «Mostrar más / menos en el seguimiento» del menú del recuadro solo escribe `seguimientoCompleto`. Con `ui.compact` prendido, la vista no cambia y la opción sigue diciendo «Mostrar más». | `Rastreador.lua:579-580` |
| H3 | Cuatro controles deciden la misma vista:<br>• «Modo compacto» (`ui.compact`);<br>• el interruptor de la página Rutas;<br>• el de Ajustes;<br>• el menú del recuadro. | `motor/Alfa/UI/Options.lua:458`; `src/Alfa_Rutas/Pagina.lua:253`, `:372`; `Rastreador.lua:579` |
| H4 | Lo guardado de Toxic: `ui.compact = true` y `rutas.seguimientoCompleto = true`, así que la vista amplia nunca sale. También `ui.shown = false` (el recuadro estaba cerrado al guardar) y `qol.hideQuestTracker = true`. | `SavedVariables/Alfa.lua` (solo lectura, 13/12 04:23) |
| H5 | Dentro de una instancia, el recuadro se esconde si `ui.instance` es «hide». Ese es el valor de fábrica. | `Rastreador.lua:4242-4249`; `motor/Alfa/UI/Interfaz.lua:29` |
| H6 | `qol.hideQuestTracker` esconde `ObjectiveTrackerFrame` sin excepción para instancias (si es protegido, fuera de combate). De fábrica está apagado. | `src/Alfa_Comodidades/Juego.lua:171-196`; `Calidad.lua:47` |
| H7 | `qol.instanceTrack` (prendido de fábrica) deja en la lista del juego solo las misiones de la mazmorra. Con el seguimiento del juego escondido, no se ve. | `src/Alfa_Comodidades/MisionesMazmorra.lua:1-16`; `Calidad.lua:65` |
| H8 | La × del recuadro lo esconde (`ui.shown = false`) con el aviso «Guardé tu guía». Un clic en la cabecera lo pliega (`Rs.Plegar`), y plegado se quedan AHORA, la flecha y sus botones. | `Rastreador.lua:2221`, `:548-560`, `:2216`, `:562-568` |
| H9 | Al esconderse el recuadro, sus botones se desacoplan y quedan sueltos, incluido el del objeto que empieza una misión (`alfaEmpieza`). Esto es lo del pedido 4; lo lleva otro equipo. | `Rastreador.lua:1983-1988`, `:2511-2514`; `src/Alfa_Comodidades/Botones.lua:392-404`, `:715` |
| H10 | El oído único del registro espera 0,2 s, lee la firma y llama a 20 oyentes. | `src/Alfa_Nucleo/Diario.lua`; `grep -rn 'AlDiario("' src motor \| wc -l` → 20 |
| H11 | Fuera de `Diario.lua`, 21 lugares nombran `QUEST_LOG_UPDATE`. La mayoría solo ponen una bandera o esperan; leen el registro entero `MisionesTiempo` (sin espera) y `PartyChat`. | `grep -rn '"QUEST_LOG_UPDATE"' --include=*.lua src motor` → 21 |
| H12 | `Tm.Leer()` recorre todo el registro con `GetInfo` y `GetTimeAllowed` en cada `QUEST_LOG_UPDATE`, `QUEST_REMOVED`, `PLAYER_ENTERING_WORLD` y `QUEST_ACCEPTED`, sin espera. | `MisionesTiempo.lua:123-150`, `:206-246` |
| H13 | Con una misión con tiempo en tu registro, `QUEST_TIMER` sale cada segundo y el recuadro se repinta entero con él. | `MisionesTiempo.lua:182-204`; `Rastreador.lua:4434` |
| H14 | Al pasar el ratón, el recuadro se repinta entero al entrar y otra vez 0,4 s después de salir. Así salen los controles de encima (Leer mi avance, Omitir, Ver detalle). | `Rastreador.lua:3709-3719` |
| H15 | `P.Evaluar` emite `ALFA_GUIA_PASO` o `ALFA_GUIA_AVANCE` al final. Como corre dentro de la pintada (`G.Vista`), un cambio de paso pide otra pintada; los dos mensajes llaman a `luego()`. | `MotorPasos.lua:1120-1134`, `:2240-2244`; `Rastreador.lua:4428-4440` |
| H16 | `PartyChat` lee el registro por su cuenta, junta 3 s y escribe «X está lista para entregar». Antes del nivel 5 lo dice una sola vez; desde el 5, siempre. | `motor/Alfa/Quests/PartyChat.lua:53-60`, `:248-257`, `:259-280`, `:345-361` |
| H17 | `ListaAviso` muestra «¡Lista para entregar!» para misiones fuera de tu ruta, con su propio suceso por misión. | `src/Alfa_Rutas/ListaAviso.lua:43-44`, `:65`, `:92-93` |
| H18 | Al entregar la misión que elegiste, `Seguida` la quita y vuelve a la guía de antes, sin ofrecer la siguiente. `Cadenas.Siguiente(qid)` existe pero nadie la llama. El recuadro dice «Esta misión abre “X”» solo en el paso de entrega. | `Seguida.lua:82-101`, `:134-145`; `Cadenas.lua:80-91`; `Rastreador.lua:1190-1191` |
| H19 | Uso en 3 días: 18 clics en renglones de «Mis misiones» y 3 en «Entregar lo listo». «Misiones de tu grupo» y «Misiones cerca» no se tocaron. `N.Uso` solo cuenta las páginas de la ventana, **no el recuadro**. | `leer_juego_4.txt:83`, `:91`; `src/Alfa_Nucleo/Uso.lua:3-18` |
| H20 | Grupo: las cuentas bajo cada meta («Ana 3/10») solo salen para quien tiene Alfa. De quien no tiene Alfa solo se dice cuando **no** lleva la misión («X no tiene…» con «Compartir»). | `Rastreador.lua:1204-1206`; `src/Alfa_Rutas/Grupo.lua:182-197`, `:276-290` |
| H21 | `C_QuestLog.IsUnitOnQuest(unit, questID)` devuelve un bool y lleva `SecretArguments = "AllowedWhenUntainted"`. El código ya la protege contra secretos. | `referencia/.../QuestLogDocumentation.lua:1066-1079`; `Grupo.lua:193-196` |
| H22 | «Tu ruta» no sabe de grupos. `RG.EnComun` solo se usa en el aviso de `RutaGrupo` y en «Tu ruta con X». El punto 22 de la 1.7.2 sigue pendiente de su sí. | `grep -n "IsInGroup\|IsInRaid\|GetNumSubgroupMembers\|RutaGrupo" Hacer.lua Optimo.lua Ajustar.lua AlDia.lua` → sin resultados; `RutaGrupo.lua:406-470`; `docs/PLAN-1.7.2.md` |
| H23 | «Sin datos» ya se resolvió en la 1.7.2: no se sabe de verdad en 29 y 27 misiones (Alianza y Horda); 318 y 311 no tienen un lugar en el mapa, pero dicen cómo se consiguen. | `docs/notas-1.7.2/tanda-2-datos.md:6-12` |
| H24 | Experiencia por hora y misiones por día:<br>• 9/12: 9 632 por hora;<br>• 10/12: 10 453 por hora;<br>• 11/12: 4 131 por hora, 33 misiones, 20 muertes, 8 h 25 min;<br>• 12/12: 4 912 por hora, 4 misiones. | `leer_juego_4.txt:57-60` |
| H25 | Los botones seguros no se mueven en combate, y `SetPropagate*` se bloquea en combate en cualquier marco. | `CLAUDE.md` (1.7.0); `Rastreador.lua:1963-2077` (lo fija y lo regresa al acabar) |
| H26 | La única comprobación de la velocidad de la cuenta es un punto manual de la 1.4.5 («la cuenta sube en unos 3 s»). `N.Confirmar` es una lista que el jugador marca, no una sonda. `/alfa confirmar` pregunta 11 sondas y ninguna es del recuadro. | `Rastreador.lua:4507-4512`; `src/Alfa_Nucleo/Confirmar.lua:75-100`; `leer_juego_4.txt:67-73` |

---

## 3. Problemas

Cada problema sigue la misma fórmula: proceso → síntoma → evidencia → impacto → solución actual y su límite → hipótesis de causa.

### P1. La vista amplia no puede salir, y el botón para pedirla no hace nada

- **Proceso:** ver más o menos en el recuadro.
- **Síntoma:** «Mostrar más en el seguimiento» se clica y no pasa nada.
- **Evidencia:** H1, H2, H3, H4.
- **Impacto:** el jugador cree que la opción está rota. Son cuatro lugares para una sola idea.
- **Solución actual y su límite:** «Modo compacto» y «Mostrar más» viven en páginas distintas; ninguno avisa del otro.
- **Hipótesis de causa:**
  - H: dos dueños para la misma vista. `ui.compact` es del motor (`motor/Alfa/UI/Interfaz.lua:28-29`, `Options.lua:458`) y `seguimientoCompleto` es de Rutas (`Rastreador.lua:53-54`).
  - I: el segundo se agregó después sin retirar el primero.
  - I: Toxic intentó ver más; `seguimientoCompleto = true` lo sugiere.

### P2. Con el recuadro cerrado, nada te dice cómo vas, y los botones flotan

- **Proceso:** seguir misiones sin el recuadro.
- **Síntoma:**
  - Fuera de las líneas del chat y la flecha, no se ve el avance.
  - Los botones del paso quedan sueltos en la pantalla. Es el pedido 4.
- **Evidencia:** H4 (`ui.shown = false` al guardar) y H6, H8, H9.
- **Impacto:** cerrar el recuadro no deja nada limpio y tampoco te deja informado.
- **Solución actual y su límite:** «Plegar» ya existe (clic en la cabecera), pero la × esconde y no pliega.
- **Hipótesis de causa:**
  - H: la × y el pliegue son caminos distintos.
  - I: Toxic lo cerró porque estorbaba. **No se sabe por qué** (pregunta 1).

### P3. En una mazmorra no hay ninguna lista de misiones a la vista

- **Proceso:** hacer las misiones de una mazmorra.
- **Síntoma:** en una mazmorra no se ven ni el recuadro ni el seguimiento del juego.
- **Evidencia:** H5, H6, H7, H4.
- **Impacto:** para ver «3/8» hay que abrir el registro (L). La función que filtra las misiones de la mazmorra (`instanceTrack`) trabaja para nadie.
- **Solución actual y su límite:** «Ventana de guía» en el menú del lobo o `/alfa guia` lo abren adentro, pero hay que saberlo (`Options.lua:476`).
- **Hipótesis de causa:** H: dos ajustes de dos módulos esconden cada uno lo suyo, y nadie revisa que quede al menos una lista.

### P4. El recuadro se repinta entero más de lo necesario

- **Proceso:** pintar el recuadro.
- **Síntoma:**
  - Pintada completa al pasar el ratón (dos);
  - pintada completa cada segundo con una misión con tiempo;
  - probablemente dos pintadas al cambiar de paso.
- **Evidencia:** H13, H14, H15. `pintarTodo` lo rehace todo (`Rastreador.lua:3768-3976`); unas 20 fuentes llaman a `luego()`.
- **Impacto:**
  - I: más basura de memoria por pintada (la mide `medir_rastreador.lua`) y más riesgo de tirón al juntarse con otra cosa.
  - En la 1.7.2 hubo tirones de 97/74/71/68/64 ms sin causa anotada (`leer_juego_4.txt:34`).
- **Solución actual y su límite:**
  - `luego()` junta una ráfaga en una pintada.
  - Pero no distingue «solo cambió el reloj» o «solo cambió el ratón encima» de «cambió todo».
- **Hipótesis de causa:**
  - H: la pintada es de todo o nada.
  - I: el costo real por pintada en el juego no se conoce.

### P5. La velocidad de la cuenta nunca se midió en el juego

- **Proceso:** comprobar en el juego.
- **Síntoma:** no hay número de «del bicho a la cuenta» ni de «pintadas por cambio».
- **Evidencia:** H26: no hay sonda; solo el punto manual «unos 3 s» de la 1.4.5 (`Rastreador.lua:4507-4512`), y nada del recuadro entre las 11 sondas (`leer_juego_4.txt:67-73`).
- **Impacto:** no se puede decir que «se siente al momento» ni detectar si una versión lo empeora.
- **Solución actual y su límite:** `/alfa rendimiento` mide tirones, pero no esta cadena.
- **Hipótesis de causa:** H: lo que no se registra con `N.PorProbar` no se mira.

### P6. «Lista para entregar» sale dos veces

- **Proceso:** avisar que ya puedes entregar.
- **Síntoma:** desde el nivel 5, para una misión fuera de tu ruta, sale una línea en tu chat y además un aviso (o Lya, si está a la vista).
- **Evidencia:** H16, H17.
- **Impacto:** ruido; va contra «un suceso, un mensaje» (`N.Suceso`, regla de la 1.3.8).
- **Solución actual y su límite:**
  - Antes del nivel 5 se dice una sola vez (1.7.3).
  - Desde el 5 hablan las dos voces. `ListaAviso` usa `suceso` y `PartyChat` no.
- **Hipótesis de causa:** H: `PartyChat` vive en el motor (`motor/Alfa`) y no consulta los sucesos del Núcleo.

### P7. Al entregar la misión que elegiste, la historia se corta

- **Proceso:** seguir una cadena.
- **Síntoma:** entregas, el mismo PNJ te da la siguiente, y la flecha se va a la guía de antes.
- **Evidencia:** H18, H19 (18 clics para elegir misiones).
- **Impacto:** I: para seguir la historia hay que abrir «Mis misiones» y clicar otra vez, unos 2 clics por eslabón.
- **Solución actual y su límite:** «Esta misión abre “X”» se lee en el paso de entrega, pero no hay botón ni continuidad.
- **Hipótesis de causa:** H: `Seguida` se diseñó como guía de dos pasos que termina al entregar.

### P8. Jugar misiones en grupo: lo de quien no usa Alfa casi no se ve, y la ruta no piensa en el grupo

- **Proceso:** misiones en grupo.
- **Síntoma:** de un compañero sin Alfa solo sabes cuando **no** tiene la misión. «Tu ruta» ordena como si fueras solo.
- **Evidencia:** H20, H21, H22, H19 («Misiones de tu grupo» sin tocar).
- **Impacto:** I: en grupo, cada uno sigue su orden y se separan. Es el pedido social de Toxic aplicado a misiones.
- **Solución actual y su límite:** `RG.Aviso` ofrece «Tu ruta con X» (si comparten 2 o más misiones). Es una oferta aparte y no la ruta normal.
- **Hipótesis de causa:**
  - H: el punto 22 se dejó pendiente por riesgo alto.
  - I: falta una vista sencilla de «quién la lleva».

### P9. El registro se lee entero varias veces por ráfaga

- **Proceso:** leer el registro.
- **Síntoma:** en una ráfaga de `QUEST_LOG_UPDATE` leen todo el Diario, MisionesTiempo (en cada evento, sin espera) y PartyChat.
- **Evidencia:** H11, H12, H16.
- **Impacto:** I: trabajo repetido en el mismo cuadro del combate (matar un bicho manda varias ráfagas). No está medido.
- **Solución actual y su límite:** el oído único (`N.AlDiario`) existe desde la 1.4.9, pero estos dos no lo usan.
- **Hipótesis de causa:** H: `PartyChat` está en el motor (`motor/Alfa`), que carga antes que el Núcleo; `MisionesTiempo` es de la 1.5.0.

### P10. El recuadro no cuenta sus clics

- **Proceso:** decidir qué sobra («menos es más»).
- **Síntoma:** no sabemos cuántas veces se usan el menú del recuadro (unas 20 opciones), «Leer mi avance», «Omitir», la × o el pliegue.
- **Evidencia:** H19 (`Uso.lua:3-18`); el menú está en `Rastreador.lua:571-654`.
- **Impacto:** cualquier recorte del menú sería a ciegas.
- **Solución actual y su límite:** `N.Uso` cuenta páginas de la ventana; el recuadro no es una página.
- **Hipótesis de causa:** H: el recuadro no pasa por `N.Uso.Clic`.

### P11. La experiencia por hora bajó del 9–10/12 al 11–12/12 (contexto, sin causa)

- **Evidencia:** H24.
- **Círculo de competencia:** esos días fueron de probar la 1.7.0 a la 1.7.2. Tuvo 20 muertes el 11/12, va en nivel 37 (misiones más lejos) y hubo sesiones de prueba. **No se le atribuye a nada del recuadro.**
- Sirve como línea base del resultado (experiencia por hora, misiones por hora) para medir esta versión con días de juego normal.

### Ya resuelto (no se propone de nuevo)

- «Sin datos» en «Mis misiones» (H23).
- La misma misión dos veces en el recuadro (1.7.0, R).
- La entrega que tardaba en limpiarse (1.7.0).
- El clic en la flecha al más cercano (1.7.1).
- Los botones flotantes con el recuadro abierto (1.7.0: 1–4 → 0).

---

## 4. Candidatos de mejora

| # | Título | Esfuerzo | Riesgo |
|---|---|---|---|
| C1 | Un solo «Mostrar más / menos» que sí funcione | S | bajo |
| C2 | La historia sigue: al entregar la misión elegida, Alfa sigue con la siguiente | S/M | bajo |
| C3 | En una mazmorra siempre ves tus misiones | S | bajo |
| C4 | Una sola voz para «lista para entregar» | S | bajo |
| C5 | El recuadro pinta solo lo que cambió | M | medio |
| C6 | Medir en el juego lo que tarda la cuenta | S | bajo |
| C7 | El recuadro cuenta sus clics | S | bajo |
| C8 | El registro se lee una vez por ráfaga | S/M | medio |
| C9 | En grupo: quién lleva cada misión, con o sin Alfa, al pasar el ratón | S/M | bajo |
| C10 | «Tu ruta» en grupo: lo que hacen juntos primero (punto 22) | L | alto |

### C1. Un solo «Mostrar más / menos» que sí funcione

- **Para el jugador:** el botón «Mostrar más» del recuadro hace lo que dice, siempre, y la vista se elige en un solo lugar.
- **Problema:**
  - H: H1–H4.
  - I: Toxic quiso ver más y no pudo.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Combinaciones de ajustes en que «Mostrar más» no cambia nada | 1 (`ui.compact = true`) | 0 |
  | Controles que deciden la vista | 4 | 2 (el menú del recuadro y una casilla), sobre **un** solo ajuste |

- **Qué se haría:**
  - `compacto()` lee un solo ajuste.
  - Una migración (la 15) pasa `ui.compact = true` a `rutas.seguimientoCompleto = false` y retira «Modo compacto» de Ajustes > Guía > Ventana. Así, quien lo tenía prendido sigue viendo lo mismo hoy, y después el botón sí cambia.
  - Se regenera `IndiceFilas.lua` con `tools/indice_ajustes.py`.
- **Archivos:**
  - `src/Alfa_Rutas/Rastreador.lua` (248-251, 571-580);
  - `motor/Alfa/UI/Options.lua:458`;
  - `src/Alfa_Rutas/Pagina.lua:253`, `:372`;
  - `motor/Alfa/UI/IndiceFilas.lua`;
  - la migración 15 (donde viven las demás);
  - `tools/banco/prueba_ajustes.lua` (las 3 fases).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* el banco arranca con valores de fábrica y nunca tiene esta combinación; lo guardado de Toxic sí.
  - *Primeros principios:* una vista, un ajuste. Hoy dos ajustes deciden lo mismo y uno le gana al otro en silencio.
  - *Segundo orden:* retirar `ui.compact` toca a quien lo prendió. La migración debe dejarle la vista que ve hoy, no la amplia.
  - *Inversión:* fallaría si la migración destapa la vista amplia a quien la quería compacta, o si un perfil importado (`Alfa:perfil:1`) trae `ui.compact`. Hay que traducirlo también al importar.
  - *Círculo de competencia:* el choque lo sé por código y por su archivo. Qué vista prefiere él, no lo sé (pregunta 2).

### C2. La historia sigue: al entregar la misión que elegiste, Alfa sigue con la siguiente

- **Para el jugador:**
  - Si al entregar te dan la siguiente de la misma historia y la tomas, Alfa la sigue sola, sin clic.
  - Si la siguiente se toma en otro lado, el recuadro dice «Sigue: “X”, en <zona>» con «Seguirla», y se va solo al rato.
- **Problema:**
  - H: H18, H19.
  - I: P7, unos 2 clics por eslabón.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Clics para seguir una cadena de 3 misiones | 4 (abrir «Mis misiones» y clicar el renglón, en cada eslabón) | 0 si el mismo PNJ da la siguiente; 1 si es en otro lado |
  | Escena en el banco con una cadena de 3 | — | falla con HEAD |

- **Qué se haría:**
  - En `Seguida`, tras `QUEST_TURNED_IN` de la seguida, se abre una ventana de unos 10 s.
  - Si en ella llega `QUEST_ACCEPTED` de una misión que está en `Cadenas.Siguientes(qid)`, se llama a `Se.Seguir(nueva)` en vez de volver a `d.antes`.
  - Si no, una sugerencia de una línea (el renglón de sugerencia que ya existe) con `sirve` hasta que la tomes o pasen unos minutos.
- **Archivos:** `src/Alfa_Rutas/Seguida.lua`, `Cadenas.lua` (se reusa), `Rastreador.lua` (la sugerencia) y, si hace falta, `IrMision.lua`.
- **Modelos mentales:**
  - *Mapa ≠ territorio:* las cadenas vienen de VMaNGOS/CMaNGOS. Lo propio de Forever (id ≥ 30000) puede no tener «siguiente», y ahí no se inventa.
  - *Primeros principios:* si elegiste una historia, lo más probable es que quieras su siguiente capítulo. Aceptarla ya es tu decisión, no hace falta preguntar.
  - *Segundo orden:* seguirla sola puede sacarte de tu guía hacia otra zona. Por eso solo es automático si la **tomaste**; si no, es una línea que caduca.
  - *Inversión:* fallaría si un PNJ da dos cadenas y se toma la de otra historia. Se exige que esté en `Cadenas.Siguientes(qid)`, no solo el mismo PNJ.
  - *Círculo de competencia:* sé que la relación existe en los datos. No medí cuántas de sus 33 misiones del 11/12 eran de cadena.

### C3. En una mazmorra siempre ves tus misiones

- **Para el jugador:** dentro de una mazmorra ves sus misiones aunque el recuadro se esconda ahí.
- **Problema:**
  - H: H5, H6, H7.
  - I: con su configuración, son cero listas a la vista.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Listas de misiones visibles dentro de una instancia (con `hideQuestTracker = true` y `ui.instance = "hide"`) | 0 | 1 |
  | Prueba del banco con `EnInstancia()` verdadero | — | `ObjectiveTrackerFrame` visible; falla con HEAD |

- **Qué se haría:**
  - `Ju.AplicarSeguimiento` no esconde el seguimiento del juego mientras estés en una instancia **y** el recuadro de Alfa no se vea ahí. Gracias a `instanceTrack`, solo trae las de la mazmorra.
  - Al salir, se vuelve a esconder.
  - La otra opción es que el recuadro salga plegado adentro; es decisión de Toxic (pregunta 4).
- **Archivos:** `src/Alfa_Comodidades/Juego.lua:171-196`, `Rastreador.lua` (exponer `Rs.DebeVerse`) y `MisionesMazmorra.lua` (solo leer).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* no sé si en Forever `ObjectiveTrackerFrame` es protegido. El código ya lo trata (`IsProtected` → `N.FueraDeCombate`); entrar peleando lo deja para el final del combate.
  - *Primeros principios:* «siempre una lista de tus misiones, nunca dos». Dos «ocultar» de dos módulos no deben sumar cero.
  - *Segundo orden:* el seguimiento del juego trae su propio estilo y lugar. Con `instanceTrack` son pocas líneas.
  - *Inversión:* fallaría si tapa algo del juego en la mazmorra, como los marcos de jefe. Hay que verlo en el juego.
  - *Círculo de competencia:* el plano de mazmorra sigue «Sin ver» en su lista (`leer_juego_4.txt:73`). No he visto una mazmorra de Forever con esto.

### C4. Una sola voz para «lista para entregar»

- **Para el jugador:** cuando una misión queda lista, te enteras una vez.
- **Problema:**
  - H: H16, H17.
  - I: dos voces desde el nivel 5.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Mensajes por misión que queda lista (solo, fuera de la ruta, nivel ≥ 5) | 2 | 1 |
  | En grupo con `party.chat` | 1 (sale al chat del grupo) | sigue igual |

- **Qué se haría:**
  - Solo: si `ListaAviso` va a decirlo (misión fuera de la ruta), `PartyChat` no escribe esa línea en tu chat.
  - Ambos consultan el mismo `N.Suceso("rutas.lista.<qid>")`.
  - La línea no se pierde: queda en «Lo que me perdí».
- **Archivos:** `motor/Alfa/Quests/PartyChat.lua:259-280`, `src/Alfa_Rutas/ListaAviso.lua` y `src/Alfa_Nucleo/Momentos.lua` (solo usar).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* en el juego, con Lya a la vista, el aviso lo dice Lya (`K.AvisoPorLya`). Hay que contar voces con y sin Lya.
  - *Primeros principios:* un suceso, un mensaje. La regla ya existe en la casa (`N.Suceso/N.Visto`).
  - *Segundo orden:* quien usaba el chat como historial pierde esa línea; por eso queda en «Lo que me perdí».
  - *Inversión:* fallaría si se calla también en grupo, donde el chat es para los demás. Solo cuando vas solo.
  - *Círculo de competencia:* sé que hay dos voces. Cuál prefiere él no lo sé (pregunta 3).

### C5. El recuadro pinta solo lo que cambió

- **Para el jugador:** el recuadro reacciona igual de rápido y le pide menos al juego, sobre todo en pelea y con misiones con tiempo.
- **Problema:**
  - H: H13, H14, H15.
  - I: unas 2 pintadas por pasada del ratón, 1 por segundo con misión con tiempo, y probablemente 2 por cambio de paso.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Pintadas completas por cambio del registro (`Rs.Pintar` contado en el banco) | sin medir (1–2 estimadas) | 1 |
  | Pintadas por pasada del ratón | 2 | 0 completas (solo mostrar u ocultar los controles de encima) |
  | Pintadas por segundo con misión con tiempo | 1 | 0 completas (solo el texto del reloj) |
  | KB por pintada (`medir_rastreador.lua`) | sin medir | se miden; no deben subir |

- **Qué se haría:**
  - Un camino ligero para el reloj y para «encima», que solo toca su texto o muestra y esconde sus controles.
  - Una bandera de «sucio» para que el ratón repinte entero solo si algo cambió desde la última pintada.
  - Evaluar la guía **antes** de pintar, para que el `ALFA_GUIA_PASO` emitido dentro no pida otra pintada.
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua` (`luego`, `pintarTanda`, `Rs.Encima`, `pintarTodo` y el reloj) y `src/Alfa_Comodidades/MisionesTiempo.lua` (emitir solo si cambia el texto). Se protege con `prueba_170_recuadro`, `galeria170_recuadro` y `tools/regresion.py`.
- **Modelos mentales:**
  - *Mapa ≠ territorio:* en el banco, pintar no cuesta lo que en el juego (`SetText`, `SetPoint`, medir textos). El costo se mide en el juego (C6).
  - *Primeros principios:* se pinta cuando cambia lo que ves, no cuando pasa algo.
  - *Segundo orden:* menos pintadas es menos basura y menos recolección; los tirones de la 1.7.2 sin causa anotada bajarían (no está probado).
  - *Inversión:* fallaría si un control de encima deja de actualizarse, por ejemplo «Leer mi avance» con otro estado. Con la bandera de «sucio» se repinta entero solo cuando haga falta.
  - *Círculo de competencia:* los disparadores los conozco por el código. Los ms reales por pintada no.

### C6. Medir en el juego lo que tarda la cuenta

- **Para el jugador:** nada visible. Para la versión es la prueba de que «se siente al momento», y una alarma si otra versión lo empeora.
- **Problema:**
  - H: H26, y «hacer:mirar» 16,0 ms en el juego (`leer_juego_4.txt:69`, tabla de la sección 1).
  - I: P5.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | p95 de «cambió la firma del registro → terminó la pintada que lo muestra» | sin medir (≈ 0,25–0,35 s estimado) | ≤ 0,5 s |
  | Pintadas por cambio | sin medir | 1,0 |
  | «hacer:mirar» en el juego | 16,0 ms (1.7.2) | ≤ 8 ms, confirmado con la sonda «Alfa sin tirones» que ya existe |

- **Qué se haría:** una sonda `N.PorProbar{ id = "rutas.cuenta", callado = true }`. Anota en `Medidas`, por sesión, el tiempo y las pintadas por cambio, y `/alfa rendimiento` y `leer_juego.py` lo leen.
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua`, `src/Alfa_Nucleo/Diario.lua` (marca de tiempo de la firma), `src/Alfa_Nucleo/Medidas.lua` y `tools/leer_juego.py` (solo mostrarlo).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* es justo lo que el banco no ve, porque en él las ráfagas del juego son otras.
  - *Primeros principios:* sin número no hay «mejoró».
  - *Segundo orden:* con el número, C5 y C8 se pueden aceptar o tirar con datos.
  - *Inversión:* fallaría si la sonda pesa. Solo guarda dos números por cambio, sin tablas nuevas por evento.
  - *Círculo de competencia:* sé medir en el banco; en el juego dependo de que Toxic juegue una sesión normal.

### C7. El recuadro cuenta sus clics

- **Para el jugador:** nada visible. Sirve para quitar después lo que nadie usa del menú del recuadro, que tiene unas 20 opciones.
- **Problema:**
  - H: H19 y `Rastreador.lua:571-654`.
  - I: P10.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Acciones del recuadro contadas | 0 | todas: menú, controles de encima, ×, pliegue, «Seguirla», «Compartir» |
  | A la semana | — | una lista de opciones del menú con 0 usos, para recortar en la 1.7.8 |

- **Qué se haría:** `N.Uso.Anotar("recuadro", clave)` en cada acción, con nombres legibles (`N.Uso.Nombrar`). Todo queda en la PC, como hoy.
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua` y `src/Alfa_Nucleo/Uso.lua` (solo usar).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* lo que creemos que se usa contra lo que se usa. Ya pasó con «Mis misiones», donde solo se tocan 2 de 5 botones.
  - *Primeros principios:* «menos es más» necesita saber qué es «menos».
  - *Segundo orden:* el recorte del menú sale de datos y no de gustos.
  - *Inversión:* fallaría si el conteo crece sin tope. `Us.TOPE` ya lo limita.
  - *Círculo de competencia:* el mecanismo lo conozco (`Uso.lua`). Cuánto tardan los datos en servir: la 1.7.0 pidió 7 entradas (`leer_juego_4.txt:80`).

### C8. El registro se lee una vez por ráfaga

- **Para el jugador:** pelear con misiones pesa menos; no se nota a simple vista.
- **Problema:**
  - H: H11, H12, H16.
  - I: por lo menos 3 lecturas completas por ráfaga.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Lecturas completas del registro por ráfaga de `QUEST_LOG_UPDATE`, contando `GetInfo` y `GetQuestObjectives` en el banco | estimado 3 (Diario, MisionesTiempo, PartyChat), sin medir | 1 |
  | `Tm.Leer` por evento | 1 | 0 (se cuelga del Diario, que ya espera 0,2 s) |

- **Qué se haría:**
  - `MisionesTiempo` escucha `N.AlDiario`; deja `QUEST_ACCEPTED` para anotar cuándo la tomaste.
  - `PartyChat` toma lo que ya leyó el Diario: la firma y los objetivos, por medio de `rawget(_G, "AlfaNucleo")` al conectar.
- **Archivos:** `src/Alfa_Comodidades/MisionesTiempo.lua:236-246`, `motor/Alfa/Quests/PartyChat.lua:345-370` y `src/Alfa_Nucleo/Diario.lua` (exponer lo leído).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* en el juego, un bicho manda varias ráfagas; el banco manda las que la escena diga.
  - *Primeros principios:* un dato del juego se lee una vez y se comparte.
  - *Segundo orden:* `PartyChat` pasaría a depender del Núcleo. Sin él (si el Núcleo no carga), debe seguir leyendo solo.
  - *Inversión:* fallaría si `MisionesTiempo` deja de ver una misión con tiempo que falla. Su reloj de 1 s (`N.Cada`) sigue releyendo cada `CADA_LECTURA`.
  - *Círculo de competencia:* el orden de carga motor → Núcleo lo sé por CLAUDE.md. Lo que pesa cada lectura en el juego no lo sé (C6).

### C9. En grupo: quién lleva cada misión, con o sin Alfa, al pasar el ratón

- **Para el jugador:** en grupo, al pasar el ratón por una misión del recuadro sale una línea: «Ana 3/10 · Leo la lleva · Iván no la tiene».
- **Problema:**
  - H: H20, H21, H19.
  - I: de quien no tiene Alfa solo se sabe lo que le falta.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | Compañeros con estado conocido al pasar el ratón (grupo de 4, 1 con Alfa) | 1 con cuenta; los demás solo si no la tienen | 4 de 4 (cuenta o «la lleva / no la tiene»), salvo valores secretos |
  | Líneas nuevas fijas en el recuadro | — | 0 (solo al pasar el ratón) |

- **Qué se haría:** juntar `RG.TextoMeta` (cuentas de Alfa) con `IsUnitOnQuest` (del juego) en el detalle de encima del renglón de la misión. En combate y en mazmorras, lo secreto no se dice.
- **Archivos:** `src/Alfa_Rutas/RutaGrupo.lua:339-373`, `src/Alfa_Rutas/Grupo.lua:182-197` y `Rastreador.lua` (el detalle de encima).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* `IsUnitOnQuest` lleva `SecretArguments` («AllowedWhenUntainted»). En mazmorras y en pelea puede llegar secreto; se prueba con `issecretvalue`.
  - *Primeros principios:* para cazar juntos hay que saber quién va a lo mismo.
  - *Segundo orden:* «Compartir» ya existe. Con esta línea, compartir se vuelve obvio.
  - *Inversión:* fallaría si se pinta fijo y engorda el recuadro. Va al pasar el ratón, como manda la casa.
  - *Círculo de competencia:* no he visto el grupo en el juego con esta API. `MapaGrupo` ya la usa (`MapaGrupo.lua:94-95`).

### C10. «Tu ruta» en grupo: lo que hacen juntos primero (punto 22 de la 1.7.2, necesita el sí de Toxic)

- **Para el jugador:** en grupo, la ruta de cada uno pone primero las paradas que comparten, si el rodeo cuesta poco.
- **Problema:**
  - H: H22.
  - I: P8; cada quien su orden.
- **KPI:**

  | Medida | Hoy | Meta |
  |---|---|---|
  | De las misiones compartidas, % hechas en la misma parada (banco con `R170` y grupo simulado) | sin medir | ≥ 80 % cuando el rodeo cuesta ≤ 45 s |
  | Tiempo total de la ruta | — | no sube más de 5 % |

- **Archivos:** `src/Alfa_Rutas/Optimo.lua`, `Hacer.lua`, `Ajustar.lua` y `RutaGrupo.lua` (`RG.EnComun`).
- **Modelos mentales:**
  - *Mapa ≠ territorio:* depende de lo que manda el Alfa del compañero. Sin Alfa solo sabemos si la lleva, no dónde va.
  - *Primeros principios:* el grupo gana si las paradas compartidas se hacen juntos.
  - *Segundo orden:* toca el buscador del mejor orden, que usan **todas** las rutas. Un error ahí empeora a quien juega solo.
  - *Inversión:* fallaría si el grupo se deshace a media ruta. La ruta debe volver sola al orden de uno, como hace `Ajustar.lua`.
  - *Círculo de competencia:* el riesgo ya se calificó alto en la 1.7.2 y no se ha probado con grupos reales.

---

## 5. Opciones de paquete (esta área)

| Opción | Qué lleva | A favor | En contra | Riesgo |
|---|---|---|---|---|
| **A. Arreglar y medir** | C1, C3, C4, C6, C7 | Todo S y de riesgo bajo. Arregla lo que Toxic ya tocó (vista, mazmorra, voces) y deja números para la siguiente. | La fluidez no cambia; en el juego «se siente» poco. | bajo |
| **B. A + fluidez y cadena** (recomendada) | A + C2, C5, C8, C9 | Se siente: la historia sigue sola, el recuadro pide menos y en grupo ves quién va contigo. | C5 toca la pieza más visible; pide `regresion.py` y fotos. | medio |
| **C. B + ruta de grupo** | B + C10 | Cierra el tema «misiones en grupo» del pedido social. | C10 es L y de riesgo alto. Necesita su sí y probar con un grupo real. | alto |

Probar cada opción:
- A: las pruebas `prueba_177_*` fallan con HEAD (`tools/falla_antes.py`), y Toxic confirma C1 y C3 en el juego.
- B: además, la sonda de C6 en una sesión normal, y `regresion.py` del recuadro.
- C: además, una tarde en grupo de 3 o más.

---

## 6. Pruebas

| Qué | Dónde | Cómo |
|---|---|---|
| C1: «Mostrar más» con `ui.compact = true` cambia la vista | banco | `prueba_177_vista.lua`: pone lo guardado de Toxic, clica la opción del menú y lee `compacto()` y las piezas. Falla con HEAD. Más `prueba_ajustes.lua` (3 fases) para la migración 15. |
| C2: la cadena sigue sola | banco | `prueba_177_cadena.lua` con `R170`: sigue A, entrega A, acepta B (siguiente de A). La seguida pasa a B, sin volver a la guía. Falla con HEAD. |
| C3: lista visible dentro de una mazmorra | ambos | Banco: `EnInstancia()` verdadero, `hideQuestTracker = true`, `ui.instance = "hide"` → `ObjectiveTrackerFrame` visible; al salir, escondido. Juego: entrar a una mazmorra con misiones. |
| C4: una voz | banco | `prueba_177_una_voz.lua`: nivel 10, solo, misión fuera de la ruta queda lista. Cuenta líneas de chat más avisos = 1. En grupo con `party.chat`, la línea al grupo sigue. |
| C5: pintadas | banco | `prueba_177_pintadas.lua`: envuelve `Rs.Pintar` y cuenta por bicho, por cambio de paso, por pasada del ratón y en 60 s con misión con tiempo. `galeria170_recuadro.lua` y `tools/regresion.py` (que no cambie la foto). |
| C6: latencia y pintadas en el juego | juego | Sonda callada en `/alfa confirmar`. Toxic juega una sesión normal de 30 min o más y `leer_juego.py` lo lee. |
| C7: clics del recuadro | banco | `prueba_botones` con la página `recuadro`, y que cada acción anote su clave. |
| C8: lecturas por ráfaga | banco | Envolver `C_QuestLog.GetInfo` y `GetQuestObjectives`, mandar una ráfaga de 5 `QUEST_LOG_UPDATE` y contar. Meta: 1 lectura completa. |
| C9: quién la lleva | banco | Grupo de 4 (1 con Alfa, `IsUnitOnQuest` simulado y uno secreto): la línea de encima nombra a los 4 y omite el secreto. |
| Regresión general | banco | `prueba_170_azar` (`BANCO_AZAR=1-80`), `prueba_170_recuadro`, `prueba_140_dia` (fugas) y `prueba_172_paginas` (25 ms por cuadro). |

---

## 7. Restricciones

| Restricción | Evidencia |
|---|---|
| Nada sale solo al chat del grupo ni a canales. `party.chat` viene apagado de fábrica. | `docs/REGLAS-BLIZZARD.md` regla 3; `src/Alfa_Manada/Grupo.lua:93-95` |
| Un botón seguro no se mueve ni se esconde en combate; se usa `N.FueraDeCombate`. | CLAUDE.md (1.7.0); `Botones.lua:383-386` |
| `SetPropagate*` y `SetPassThroughButtons` se bloquean en combate en cualquier marco, y `pcall` no lo evita. | CLAUDE.md (1.7.0) |
| Una textura o un texto tiene una sola opacidad (`SetAlpha` y el alfa del color son la misma). | CLAUDE.md (1.7.0) |
| `ObjectiveTrackerFrame` puede ser protegido: se toca fuera de combate. | `Juego.lua:189-196` |
| `IsUnitOnQuest` lleva `SecretArguments`, y en mazmorras y en pelea pueden llegar secretos: `issecretvalue` primero. | `QuestLogDocumentation.lua:1066-1079`; CLAUDE.md (1.2.0) |
| Cambiar un valor de fábrica cambia a quien nunca lo tocó; si no se quiere, hace falta una migración. La última es la 14. | CLAUDE.md; grep de `N.Migracion(` → 14 |
| Un ajuste de una página propia obliga a correr `tools/indice_ajustes.py`. | CLAUDE.md (1.7.2) |
| Textos de 200 letras como mucho; `textos.py generar` tras tocar los JSON; `renombrar_texto.py` para cambiar uno. | CLAUDE.md |
| `/alfa confirmar`: cinco cosas como mucho; lo demás, `solo = true` o `callado = true`. | CLAUDE.md (1.7.1, 1.7.2) |
| El recuadro es uno solo y nada flota. Lo nuevo va al pasar el ratón o reemplaza algo. | memoria `recuadro-simple-rutas-optimas` |
| `ceder` nunca dentro de un `pcall`. | CLAUDE.md (1.7.0) |

---

## 8. Supuestos (sin comprobar)

1. Del bicho a la cuenta visible pasan unos 0,25 a 0,35 s. Se infirió del código (0,2 s del Diario y 0,05 s del recuadro) y no se midió.
2. Un cambio de paso hace dos pintadas: `ALFA_GUIA_PASO` se emite dentro de la primera. Se infiere del orden del código.
3. `ui.shown = false` en su último guardado fue a propósito, y no un cierre de prueba.
4. En Forever, el seguimiento del juego (`ObjectiveTrackerFrame`) se comporta como en `referencia/` y muestra las misiones vigiladas.
5. Muchas cadenas de Forever (id ≥ 30000) no tienen «siguiente» en los datos.
6. La mejora de «hacer:mirar» de la 1.7.3 (5–6,6 ms en el banco) se sostiene en el juego.
7. La caída de experiencia por hora del 11–12/12 se debe a sesiones de prueba y a más muertes, no al recuadro.

---

## 9. Dudas para Toxic

1. Tu último guardado tiene el recuadro **cerrado**. ¿Lo cerraste a propósito? ¿Qué te estorbaba? ¿Te serviría que la × lo **plegara** (deja AHORA y sus botones) en vez de esconderlo?
2. Tienes prendido «Modo compacto» y también pediste «Mostrar más». Hoy la vista amplia no puede salir. ¿Cuál quieres ver?
3. Cuando una misión queda lista, ¿prefieres la línea en tu chat o el aviso con su botón «Llévame a entregarla»? Hoy salen los dos.
4. En las mazmorras, ¿prefieres que salga el seguimiento del juego, solo con las misiones de esa mazmorra, o el recuadro de Alfa plegado?
5. Al entregar una misión que elegiste, si te dan la siguiente de su historia y la tomas, ¿que Alfa la siga solo?
6. Punto 22 («Tu ruta» con tu grupo, riesgo alto): ¿sí para esta versión o para la siguiente?

---

## 10. Cruce con otras áreas

- **Pedido 4, el objeto que empieza una misión.**
  - El mecanismo: al esconderse, el recuadro llama a `desacoplar()` (`Rastreador.lua:1983-1988`, `:2511-2514`), que llama a `Bt.Acoplar(nil)` (`Botones.lua:392-404`), y los botones del paso, incluido `alfaEmpieza`, quedan sueltos.
  - Si se resuelve con «la × pliega», también se arregla P2.
  - Si se resuelve escondiendo los botones con el recuadro, debe ir con `N.FueraDeCombate`, porque son botones seguros.
- **Social, pestañas del chat.** Las líneas de `PartyChat` llevan su marca (`Cg.Marca`). Si alguien arma una pestaña «Grupo», esas líneas son parte de lo que la llena. C4 baja su cantidad.
