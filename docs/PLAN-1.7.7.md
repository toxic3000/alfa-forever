# Plan de la 1.7.7 — «Cada cosa en su lugar»

**Propuesta: nada de esto está programado todavía.** Es el análisis completo de la 1.7.7 y espera el visto bueno de
Toxic antes de tocar una línea. El tema sale de los tres pedidos: los botones del paso van con su recuadro, lo que dice
tu grupo va en su pestaña y cada persona del grupo lleva su propio color. Las 20 mejoras siguen la misma idea: que Alfa
diga cada cosa una vez, en su lugar y solo cuando sirve.

**H** = hecho que otro puede verificar (archivo:línea o comando con su salida). **I** = interpretación. **S** = supuesto,
con la forma de comprobarlo.

## El pedido de Toxic (13/12/2026)
«Hoy quiero una versión enfocada en cómo seguir misiones, la comunicación y lo social; lo hemos dejado de lado.»
1. **Pestañas del chat a mi manera.** Hoy tengo General, donde va todo revuelto, y el registro de combate. Quiero crear
   pestañas propias (solo la hermandad, solo el grupo) y que, si estoy en grupo, se me cree sola una pestaña «Grupo».
2. **Los cuadritos del grupo se ven muy parecidos.** Con 20 personas todo se vería igual: que cada uno se vea distinto.
3. **El ícono del objeto que empieza una misión se queda en la pantalla** cuando quito el recuadro. Lo pedí dentro del
   recuadro: que vaya ligado a él y que cualquier acción del recuadro le afecte también.
4. **Unas 20 mejoras más** con ese enfoque, apoyadas en los cinco modelos mentales, que se sientan.

«Antes de hacer cualquier cosa, el análisis bien a detalle. Una versión buena, estable, que se sienta el cambio y de
calidad.»

## Método
El de la 1.6.1 y la 1.7.0:
1. **Fórmula del problema** por frente y por mejora: proceso → síntoma → evidencia → impacto → solución actual y su
   límite → hipótesis de causa.
2. **Los cinco modelos**, cada uno con una pregunta concreta para esta versión:

| Modelo | La pregunta en la 1.7.7 |
|---|---|
| Mapa ≠ Territorio (Korzybski) | ¿Qué dicen el código, el banco y las ayudas, y qué hace el juego de Toxic? (Ayudas que prometen lo contrario de lo que pasa, un banco donde 8 de 9 clases tienen el mismo color, un chat que el banco no imita.) |
| Primeros principios (Feynman) | ¿Qué es lo mínimo que tiene que pasar, dicho para un niño? (Un botón seguro solo se esconde fuera de pelea; una pestaña es una lista de tipos; 9 colores no alcanzan para 40 personas.) |
| Segundo orden (Howard Marks) | ¿Y luego qué? (Si el ícono se va con el recuadro y Toxic lo tiene cerrado, ¿con qué usa el objeto? Si Alfa crea pestañas, ¿qué pasa con /cast en pelea?) |
| Inversión (Munger) | ¿Cómo lo haríamos peor? (Un Show en pelea, una pared invisible, un arcoíris de 40 colores, un mensaje que Alfa manda solo al grupo.) |
| Círculo de competencia (Buffett) | ¿Lo sabemos hacer y probar en el banco, o depende de algo que solo el juego contesta? Lo segundo va con sonda y plan B, nunca a ciegas. |

3. **Un KPI por mejora** con línea base y meta. Orden de preferencia de la base: (1) lo guardado del juego de Toxic con
   `tools/leer_juego.py --detalle`; (2) el banco; (3) el código, diciendo cuál. Después se mide igual: la misma
   herramienta, en el banco con una prueba que **falla con el código de hoy** (`tools/falla_antes.py`) y en el juego
   con una sonda callada en `/alfa confirmar` o un contador local (`N.Uso`, `Nucleo/Medidas.lua`), sin nombres.

Cada pieza lleva una letra y un número para seguirla en commits, notas y pruebas: **T** (territorio), **B** (banco),
**R** (recuadro), **P** (pestañas), **G** (cuadritos de grupo) y **1–20** (mejoras).

## El mapa
```
                                   Alfa 1.7.7
                              «Cada cosa en su lugar»
      ┌───────────────┬──────────────┼───────────────┬──────────────────┐
  Frente T         Frente B      Tres pedidos         20 mejoras        Cómo se trabaja
  (el juego        (el banco      R · P · G          seguir · comunicar
   contesta)        imita)                            · social · medir

  De dónde sale cada cosa en la pantalla y qué frente la toca:

  CHAT DEL JUEGO (ChatFrame1..10, FCF_*)                     ← P crea pestañas del juego
    General ─ 48 tipos + 11 canales                          ← 10 (una sola salida), 11 (no leído)
    «Grupo» (nueva) ─ PARTY, RAID, INSTANCE…                 ← P4, 8 (al grupo solo lo que sirve)
    lo que escribe Alfa: B.Escribir, N.Imprimir, PartyChat   ← 6, 10
           │
  RECUADRO DE TU GUÍA (Rutas/Rastreador.lua, AlfaRastreador)
    cabecera · AHORA · cómo llegas · Luego · una sugerencia  ← 1 (mostrar más), 2 (cadena), 19 (una pregunta)
    menú ⋯ (Busco grupo, Ahora no…)                          ← 3, 9, 13
    línea «Ahora» ── C.Acoplar(F, x, y) ──┐
                                          ▼
  BOTONES DEL PASO (Comodidades/Botones.lua, botones seguros hijos de UIParent)
    AlfaTargetButton · AlfaQuestItemButton · AlfaHearthButton · AlfaRareButton
                                          ← R: un solo dueño, se van con el recuadro
           │
  SEGUIMIENTO DEL JUEGO (ObjectiveTrackerFrame) escondido por qol.hideQuestTracker
                                          ← 4 (en mazmorra, la lista de esa mazmorra)
           │
  CUADRITOS DE GRUPO (Curación/Marcos.lua + Color.lua; prendidos de fábrica)
    color = clase × 0,5 + 0,04  (9 colores)                  ← G: tono por persona dentro de su clase
           │
  «MIS MISIONES» (Rutas/Pagina.lua) ── lo más abierto (39 de 42)
    renglones · «Misiones de tu grupo»                       ← 5 (quién la lleva), 12 (pídesela)
           │
  MI MANADA / RED DE ALFA (Manada/*.lua)                     ← 13 (solo si alguien oye), 14, 15
           │
  MEDIR (Uso.lua, Medidas.lua, Confirmar.lua)                ← 16, 17, 18, 20
```

## Lo que hay hoy (H)

| Tema | Lo que hay | Evidencia | Lo que falla |
|---|---|---|---|
| Botones del paso | 4 botones seguros que el recuadro acomoda en su línea «Ahora» | `Comodidades/Botones.lua:313-319`, `Rastreador.lua:1974-1978` | Al esconderse el recuadro los manda «sueltos» (`desacoplar`, `Rastreador.lua:1981-1988`); la visibilidad solo mira `not N.Oculto()` (`Botones.lua:912`). La ayuda de mazmorras promete lo contrario (`motor/Alfa/UI/Options.lua:477`). El banco exige el error (`prueba_170_acciones.lua:333-337`) |
| Pestañas | Alfa solo viste las ventanas (`Comodidades/Chat.lua:271-284`) | grep: 0 usos de `FCF_OpenNewWindow` para crear | No crea pestañas. El banco no imita el chat: un global sin imitar es un comodín que devuelve nil (`tools/banco/mock.lua:50-55`) |
| Cuadritos | «Por clase» de fábrica, intensidad Normal | `Curacion/Color.lua:193-209`, `Marcos.lua:558-563` | El color sale solo de la clase: dos de la misma clase son idénticos (ΔE00 0). El banco da guerrero a todos y el mismo color a 8 de 9 clases (`tools/banco/api.lua:30, 271-272`) |
| Seguir misiones | Recuadro, flecha, «Mis misiones», misión elegida (`Seguida.lua`) | `Rastreador.lua:248-252, 579-580` | «Mostrar más» no hace nada con `ui.compact` prendido; al entregar la elegida no sigue la cadena (`Seguida.lua:134-145`) |
| Comunicación | PartyChat al grupo o a tu chat, avisos con suceso | `PartyChat.lua:208-237` | Todo va al grupo aunque nadie más lleve la misión; 11 lugares escriben directo a `DEFAULT_CHAT_FRAME` |
| Social | Red oculta de Alfa, Mi manada, compañeros guardados | `Manada/Red.lua`, `Companeros.lua:111-148` | Casi todo depende de que el otro use Alfa; con desconocidos se queda callado |
| Medición | `N.Uso` por página, `/alfa rendimiento`, `/alfa confirmar` | `Uso.lua:107-115, 159-165` | El recuadro, sus botones y el chat no se cuentan |

### Línea base del juego de Toxic
**Advertencia:** lo medido es de la 1.7.0 a la 1.7.2 (11/12–12/12) y un minuto de la 1.7.5. **La 1.7.6 está instalada
y sin jugar**; desde la 1.7.3 nada se ha visto en el juego (`leer_juego.py --detalle`, sección 1; informe 6 §0).

| # | Medida | Hoy | Fuente |
|---|---|---|---|
| B1 | Botones del paso a la vista, fuera de pelea, con el recuadro cerrado por él | hasta 4 tipos; en su último guardado, el del objeto brillando con 4 objetos que empiezan misión | informe 6 §8 |
| B2 | Formas de apartar un objeto que empieza misión sin usarlo | 0 | `Empieza.lua:89-132` |
| B3 | Pestañas de chat a la vista | 2 (General y Registro de combate) | `chat-cache.txt` |
| B4 | Tipos de mensaje en General | 48 + 1 de comunidad + 10 de zona | ídem |
| B5 | Pestañas creadas y abandonadas | 2 («Clan» y «Hermandad», cerradas, 0 tipos) | ídem |
| B6 | Pasos para tener una pestaña solo de grupo | ≈12 clics más el nombre (hasta 17 con banda e instancia) | código del menú y del diálogo del juego |
| B8 | Líneas de Alfa que caen en General | 100 % | `Varios.lua:20-24` |
| B9 | Cuadros de grupo con el color de otro / grupos con algún par repetido | 36 % de los cuadros y 72 % de los grupos de 5; 89 % de los cuadros en 20 | informe 6 §9 (Monte Carlo con la mezcla de sus 68 compañeros) |
| B10 | ΔE00 mínimo entre clases distintas (Normal) | 11,5 (chamán–brujo) | informe 6 §9 |
| B11 | Ajustes que deciden cuánto muestra el recuadro / cuántos no hacen nada en su estado | 2 / 1 | informe 6 §7.4 |
| B12 | Ritmo real contra el plan | ×2,04 (211 s contra 103 s por paso) | `Hora.Factor`, informe 6 §11 |
| B13 | Cuadros de más de 10 ms por hora jugando | mediana 20/h (5–100) | `medidas`, informe 6 §3 |
| B14 | Tirones de 25 ms o más sin causa | 12 de 29 | ídem |
| B15 | Clics que se miden en el recuadro, sus botones y el chat | 0 | `Uso.lua:159-165` |
| B16 | Tarjetas «Lo que llevas vale…» | 5 en 45 min (12/12) | `momentos.recientes` |
| B17 | Experiencia por hora | 4 434 | `leer_juego.py` sección 4 |

Además (H, informe 6): un guerrero de nivel 37; 0 errores y 0 bloqueos con la 1.7.x; 68 compañeros, 61 vistos una sola
vez; grupos de 5 como mucho, sin banda y sin hermandad; como mucho 2 usuarios de Alfa en su facción; «Mis misiones»
abierta 39 de 42 veces; Curación nunca abierta; recuadro cerrado (`ui.shown = false`) con `ui.compact = true` y
`rutas.seguimientoCompleto = true`; `qol.hideQuestTracker = true`; `party.chat`, `chatEcho`, `chatOnlyNeeded` y
`chatHideOthers` en true; `party.panel = false`; `manada.compartir` prendido; 7 ranuras de chat libres de 10.

## La tensión de esta versión
Toxic pide tocar tres cosas delicadas a la vez: botones seguros, el chat del juego y los colores de todos los que usan
Curación sin saberlo. Las reglas:
1. **Lo nuevo funciona con cualquiera.** Sus compañeros no usan Alfa (61 de 68, una sola vez). Lo que solo sirve entre
   usuarios de Alfa no se agrega; lo que ya existe se apaga cuando nadie oye (mejora 13).
2. **Nada se manda solo al chat de otros** (regla 3 de `REGLAS-BLIZZARD.md`). Todo lo que sale al grupo lleva un clic suyo;
   lo automático solo puede salir **menos** (mejora 8).
3. **Nada flotando y un solo recuadro.** Los botones del paso van con él; nada nuevo se dibuja fuera.
4. **Nada nuevo en el menú.** Los siete nombres se quedan, sin páginas ni ventanas nuevas: las pestañas se crean desde
   el clic derecho de la pestaña del juego; los colores no traen ajuste nuevo.
5. **Lo visual se enseña antes.** Foto de los botones a media luz, foto de las pestañas y maquetas de los tonos. Toxic
   juega la versión completa antes de publicarla.
6. **Cada arreglo con su prueba que falla primero** (`tools/falla_antes.py`), y lo que el banco no puede imitar va al
   Frente T con una sonda callada.
7. **En pelea, nada protegido.** Show, Hide, SetPoint, SetAttribute y EnableMouse en marcos seguros esperan con
   `N.FueraDeCombate`; `SetPropagate*` y `SetPassThroughButtons` nunca; `HideUIPanel`/`FCF_Close` desde Alfa, nunca en
   pelea. Valores secretos: nunca compararlos, indexar con ellos ni hacer cuentas.

---

## Frente T — Lo que Toxic mira primero en el juego
Korzybski y Buffett: hay cosas que deciden el diseño y solo el juego las contesta. Van antes de escribir el código que
depende de ellas.

| # | Qué se mira | Cómo (solo lectura) | Qué decide |
|---|---|---|---|
| T1 | **Jugar la 1.7.6** una tarde normal (sola y en grupo) y volver a leer lo guardado | `.venv/Scripts/python -I -X utf8 tools/leer_juego.py --detalle` | La línea base real de esta versión. Hoy todo es de la 1.7.0–1.7.2 |
| T2 | Ventanas reservadas, estilo y susurros del chat | `/dump C_ChatInfo.GetNumReservedChatWindows(), GetCVar("chatStyle"), GetCVar("whisperMode"), type(FCF_OpenNewWindow), type(AddChatWindowMessages)` | Cuál es la primera ranura libre (debería ser la 4); si escribir en «Grupo» sin /p sale en /decir («im»); si la plantilla «Susurros» tiene sentido («inline») |
| T3 | Teclas puestas para los botones del paso | Sonda callada: `GetBindingKey("CLICK AlfaQuestItemButton:LeftButton")` y las de blanco, piedra y raro | Si «guardados con la tecla viva» le sirve a él (R) |
| T4 | Si la tecla llega a un botón escondido | Sonda callada en el PostClick (R, pieza R5) | Si entra el plan B de R (R7) |
| T5 | Compuerta de contaminación del chat | Con `/console taintLog 1` y /reload: crear «Grupo» y, en la misma sesión y en pelea, /cast escrito en las dos cajas, una macro, hablar al grupo en una mazmorra, cerrar «Grupo» con clic medio, abrir el menú de General con la línea de Alfa y elegir «Configuración del chat». Después /reload y repetir el cierre. Volver a `taintLog 0` | Si P se puede publicar. Se espera 0 bloqueos (visibles o silenciosos) salvo, quizá, el cierre en pelea antes del /reload, que Alfa termina al acabar la pelea |
| T6 | Si la identidad del grupo llega secreta en mazmorras | Sonda callada: cuántas veces `UnitGUID`/`UnitClass` de party1..4 llegó secreta, adentro y afuera | Si el respaldo de G se usa alguna vez (la documentación dice que no) |
| T7 | Colores de clase reales de Forever | Sonda de solo lectura: `C_ClassColor.GetClassColor` de las 9 clases | La tabla de tonos de G parte del color de hoy; se confirma que Forever no los cambió |
| T8 | Si `IsUnitOnQuest` contesta bien con desconocidos | Sonda callada: un sí, un no y la pregunta de control (una misión que no existe) | Las mejoras 5, 8, 12 y 15 |
| T9 | Si `loadDeprecationFallbacks` está prendida | Sonda `solo` | Cuánto urge el arreglo de `ChatFrame_OpenChat` (va de todos modos, mejora 9) |
| T10 | Bloqueos silenciosos | Canario nuevo en `Errores.lua`: `hooksecurefunc("DisplayInterfaceActionBlockedMessage", …)` | Que el KPI «0 bloqueos» vea también los que hoy no se anotan |

**En `/alfa confirmar`, cinco cosas a la vista como mucho** (`N.POR_PROBAR_TOPE = 5`, `Confirmar.lua:122`):
1. «Los botones se van con tu recuadro» (R).
2. «Tus pestañas» (P, con los pasos de T5).
3. «Cada quien su tono» (G).
4. «Pídesela» (mejora 12: necesita su clic).
5. Un lugar libre para lo que salga al integrar.

Todo lo demás va `callado` o `solo` (T3, T4, T6–T10 y las sondas de las mejoras). Salen de la lista el «NO» del buscador
de grupos del juego (mejora 20) y el punto para mirar a ojo «la cuenta sube en unos 3 s» (mejora 16). **Pendiente de
integración:** hoy Toxic tiene 11 puntos (6 sin ver) de la 1.7.0–1.7.2; los que sigan sin ver pasan a `solo` para que
quepan los cinco de arriba.

**KPI del frente:** dudas que deciden el diseño contestadas por el juego — base 0 de 10 → meta 10 de 10 antes de
publicar (T2 y T5 antes de programar P en serio; T3 antes de cerrar R).

---

## Frente B — Lo que el banco debe imitar antes
El banco es el mapa. Hoy no puede ver ninguno de los tres pedidos (H: `api.lua:30, 271-275`; `mock.lua:50-55, 313-322`;
no existe `tools/banco/chat.lua`). Va primero, en este orden y con `tools/prueba.py` completo entre cada paso, porque
toca piezas que comparten ~300 escenas.

| # | Qué se imita | Archivo | Para qué | Guardia |
|---|---|---|---|---|
| B-1 | **Reescribir la prueba que exige el error**: después de `Rs.Ocultar()`, los botones se guardan (su tecla sigue) en vez de quedar sueltos de 36 px | `prueba_170_acciones.lua:333-355` | R | Con HEAD falla en el primer REVISA |
| B-2 | El aviso a los hijos al esconder el padre (OnHide/OnShow), como el juego | `mock.lua`, bandera **optativa** `BANCO_ONHIDE_HIJOS=1` | R (el cuadro suelto de «Ocultar Alfa») | Optativa: prendida para todos rompería escenas viejas |
| B-3 | El chat del juego: ventanas 1–10 con sus listas, `FCF_OpenNewWindow` (primera libre tras las reservadas, limpia con noDefault, 8 tipos sin él, queda elegida), `FCF_CopyChatSettings`, `FCF_Close`, PopIn que devuelve tipos a General, el reparto de cada `CHAT_MSG_*`, la reconstrucción al entrar (la oculta fuera del dock se cierra vacía), `YOU_CHANGED` que regresa canales de zona a General, `chatStyle` im/classic, `Menu.ModifyMenu("MENU_FCF_TAB")` | `tools/banco/chat.lua` (nuevo, a pedido con `dofile`) + `prueba_177_chat_banco.lua` | P, 10, 11 | Su propia prueba repite lo que hace el código del juego |
| B-4 | **Bloqueo silencioso**: `FCF_Close`/`HideUIPanel` en pelea desde Alfa da un mensaje del sistema y un contador (`DisplayInterfaceActionBlockedMessage`), no `ADDON_ACTION_BLOCKED`, y no esconde nada | `chat.lua` (mira a quien llama, como `deBanco(3)`) | P, canario T10 | Corrige la idea de los diseños de usar `NOTE("ADDON_ACTION_BLOCKED")` |
| B-5 | Clases y colores por unidad: los 9 colores reales, clase y `UnitGUID` por unidad, `GetClassColor(secreto)` con r,g,b secretos, `GROUP_ROSTER_UPDATE` con los `partyN` recorridos, un mundo de banda (raid1..40 con subgrupo) | `api.lua` y `banda.lua` **solo con `BANCO_CLASES=1`** o dentro de la prueba nueva | G | Cambiarlo para todos movería escenas que cuentan con un guerrero |
| B-6 | `GRUPO_DESCONOCIDOS(n, misiones)`: party1..N con nombre, clase, `IsUnitOnQuest` por misión (con «secreto» y «sí a todo» de opción) y ningún mensaje de Alfa. **Una sola ayuda** para P, G y las mejoras sociales | `tools/banco/comun.lua` | 5, 8, 12, 13, 15, 17, G | Hoy 6 escenas lo simulan cada una a su manera |
| B-7 | Sus ajustes de hoy: una cuenta nueva anonimizada del respaldo más reciente (las 6 de `cuentas/` son de las migraciones 0–5) | `tools/fixture_wtf.py` → `cuentas/cuenta_actual.lua` (con `--revisar`) | 17, 1, 4, 6 | Sin nombres; `fixture_wtf.py` ya anonimiza |
| B-8 | Trampas: `HideUIPanel(`, `FCF_Close(`, `FCF_ResetChatWindows(` y `ResetChatWindows(` fuera de `Pestanas.lua`, y un `DEFAULT_CHAT_FRAME:AddMessage` nuevo fuera de la salida única | `tools/trampas.py`, `tools/revisar.py` | P, 10 | `trampas.py` ya marca `ShowUIPanel` (l.16, 110, 218) |
| B-9 | Globales obsoletas: un modo del banco con `loadDeprecationFallbacks` apagada, donde `ChatFrame_OpenChat` no existe | `api.lua` (bandera) | 9 | 5 lugares de Alfa solo usan el nombre viejo |

**KPI del frente:** escenas que pueden fallar por cada pedido — base 0 de 3 (R la exige al revés, P y G no se pueden
ver) → meta 3 de 3, cada una «sí falla con HEAD».

---

## Frente R — El recuadro y su objeto

**Fórmula del problema**
- **Proceso:** seguir misiones con el recuadro; sus botones del paso (apuntar, objeto o «empieza una misión», piedra,
  raro) son botones seguros hijos de la pantalla, que el recuadro acomoda en su línea «Ahora».
- **Síntoma:** al cerrar el recuadro (la ×, su tecla, el menú, /alfa guia), en una mazmorra con «Ocultar» o al entrar con
  él cerrado, los botones salen sueltos en su lugar de siempre, de 36 px y con nombre. El del objeto brilla sin parar. Si
  lo cierras en pelea, flotan donde estaban y al terminar brincan a su lugar suelto. Con «Atenuar», el recuadro baja a
  0,35 y los botones siguen enteros.
- **Evidencia (H):** `Botones.lua:912` (`local visible = not N.Oculto()`, igual en la 1.5.0); el OnHide del recuadro llama
  a `desacoplar()` (`Rastreador.lua:2511-2514` → `1983-1988`), que deja `dentro = nil` y corre `sueltos()`
  (`Botones.lua:327-338, 392-403`); atenuar solo toca el recuadro (`Rastreador.lua:1920, 1937-1947`); la ayuda de
  mazmorras promete «la guía, sus botones y sus avisos» (`Options.lua:477`) y la de «Dentro del recuadro de tu guía»
  dice lo contrario (`Comodidades/Opciones.lua:64`); el banco exige el error (`prueba_170_acciones.lua:333-337`); en su
  juego, «Guardé tu guía» el 12/12 a las 20:56, `ui.shown = false` desde entonces, 4 objetos que empiezan misión vistos
  y 0 usados.
- **Impacto:** el ícono le flota a la derecha, brillando, en las sesiones que jugó desde el 12/12 (**unas 2**: una de
  la 1.7.2 y un minuto de la 1.7.5). Para todos los que tienen «En mazmorras: Ocultar» (de fábrica), los botones salen
  sueltos en cada mazmorra. Es la segunda vez que lo pide.
- **Solución actual y límite:** apagar «Dentro del recuadro de tu guía» (quedan sueltos siempre), apagar el botón (también
  desaparece del recuadro abierto), «Ocultar Alfa» (esconde todo) o usar cada objeto. Ninguna dice «van con el recuadro».
- **Hipótesis (H/I):** dos dueños para lo mismo. El recuadro decide dónde van y al esconderse los suelta; `Botones.lua`
  decide si se ven y solo mira `N.Oculto()`. La regla «los botones van con la guía» (`Capa.lua:106-107`,
  `Interfaz.lua:94-96`) se perdió en la 1.5.0, y en la 1.7.0 se escribió lo contrario en el código, el comentario, la
  ayuda y la prueba.

**Opciones**

| Opción | Qué es | A favor | En contra | Riesgo |
|---|---|---|---|---|
| **A. Un solo dueño y esperar la calma (recomendada)** | `Botones.lua` decide si se ven y dónde; el recuadro solo informa; lo que la pelea no deja, se hace al terminar en el mismo lugar | Cumple el pedido; sin código seguro nuevo, marcos, ajustes ni mensajes; se prueba en el banco | Si cierras en plena pelea, siguen a la vista (a media luz) hasta que termina; toca 3 archivos y una prueba vieja | Medio |
| B. × segura | Un `SecureHandlerClickTemplate` que esconde los botones al instante en pelea | Literal también en pelea | Hija del recuadro lo vuelve protegido; suelta, flota sola; solo cubre la ×; el banco no corre código restringido | Alto |
| C. Alfa 0 y sin ratón | Dejarlos a la vista invisibles | No depende de la tecla en botón escondido | Marcos invisibles con OnUpdate; más fácil fabricar otra pared como la de la 1.4.1 | Medio (queda como plan B) |
| D. Ajuste nuevo o solo cambiar el texto | Corregir ayudas o un ajuste «Dejar los botones…» | Sin riesgo de código | No cumple el pedido o suma un ajuste más | Bajo en código, alto en confianza |

**La recomendada, en palabras claras.** Los botones del paso hacen lo mismo que el recuadro. Si lo cierras, se van con
él; si lo abres, vuelven a su línea «Ahora». En mazmorras con «Ocultar», con «Ocultar Alfa» o Zen, y al entrar con el
recuadro cerrado pasa lo mismo. En plena pelea el juego no deja esconder un botón de acción: se quedan donde estaban, a
media luz y usables, y se van ahí mismo al terminar, sin brincar. Su tecla sigue sirviendo con el recuadro cerrado. Quien
los quiera sueltos como antes apaga «Dentro del recuadro de tu guía». Sin ajuste nuevo ni migración.

Los estados que decide `Botones.lua`, en orden:
1. **Sueltos:** `qol.buttonDock` apagado. Como hoy.
2. **Guardados y vacíos:** Alfa oculto o Zen. Como hoy (sin atributos: Alfa apagado apaga sus teclas).
3. **Dentro:** el recuadro está a la vista y dio su línea. De 28 px, sin nombre.
4. **Quietos:** el recuadro se escondió **solo** por la pelea con `ui.combat = hide`. Se decide con una función nueva,
   `Rs.DebeVerseSinPelea()` (es `Rs.DebeVerse` sin la línea de `ui.combat`). *Corrección de la revisión:* `Rs.DebeVerse`
   no recibe parámetro (`Rastreador.lua:4242-4249`); pasarle `true` no cambia nada y el estado 4 nunca se cumpliría.
5. **Guardados:** todo lo demás (la ×, su tecla, el menú, /alfa guia, mazmorra con «Ocultar», entrar cerrado). `Hide()`
   sin borrar atributos.

Reglas de construcción (corregidas en la revisión):
- **Un solo Show/Hide.** `ponerObjeto`, `ponerBlanco` y `ponerRaro` ya no llaman `b:Show()`/`b:Hide()`: solo anotan
  `b.alfaLleva` y atributos y llaman a `aplicarVista()`, la única que muestra o esconde, siempre por `N.FueraDeCombate`
  con la clave `comodidades.botones.lugar` (gana lo último). Si no, una de sus colas (`…item/blanco/raro`) podría correr
  después y volver a mostrar un botón guardado.
- **«Lleva algo» no es «se ve».** Leen `alfaLleva` y no `IsShown()`: `Bt.Acciones` (434), `cambioLoQueSeVe` (458),
  `enElRecuadro` (345, 361), la tarjeta del objeto en el detalle (`Rastreador.lua:1440, 1453-1454`, también con el
  detalle abierto, ~4178) y **`ObjetoMision.lua:151, 257-260, 273`** (faltaban en el diseño). `alcance()` sigue midiendo
  sin dibujar mientras `alfaLleva` sea cierto y no haya pelea, para que `tint` no se quede viejo.
- **El recuadro solo informa y calcula bien la razón.** `desacoplar()` mira `N.Oculto()`, `Rs.DebeVerse()` y la mazmorra:
  la razón es «pelea» solo si lo único que falla es `ui.combat = hide`. Su regreso temprano de hoy
  (`Rastreador.lua:1987`) vale para cualquier escondida en pelea y guardaría los botones por la razón equivocada. Avisa
  también en cada decisión de `pedidoVentana`.
- **Abrir en pelea:** los botones vuelven a alfa 1 (0,5 si está atenuado) en su lugar de antes; la línea «Estás cerca:
  clic aquí…» no se ofrece hasta la calma (`Bt.Acciones` exige `adentro`) y al terminar se acomodan una vez.
- **Opacidad:** solo el `SetAlpha` del marco del botón, nunca el de sus texturas; mínimo 0,5 mientras se puedan clicar;
  nunca alfa 0 con el ratón prendido.

**Piezas**

| # | Pieza | KPI base → meta | Prueba |
|---|---|---|---|
| R0 | Banco primero: B-1, B-2, `prueba_177_recuadro_botones.lua` (entrar cerrado, la × de verdad con `Rs.OcultarConAviso()`, la × en pelea, mazmorra, Ocultar Alfa/Zen, atenuar, guardián de lo que no cambia) y jugadas nuevas en `prueba_170_azar` (cerrar, abrir, ocultar Alfa) con su regla | Pasos del banco que exigen el error: 1 → 0 | `falla_antes.py prueba_177_recuadro_botones.lua prueba_170_acciones.lua` dice «sí falla con HEAD» |
| R1 | Un solo dueño en `Botones.lua` (estados, `alfaLleva`, `aplicarVista`, `Bt.Acoplar(marco, x, y, razon)`) | Botones a la vista con el recuadro escondido por algo que no es pelea: hasta 4 → 0 | prueba_177; `prueba_170_azar` 1–80; prueba_150_comodidades; 130, 139, 148, 151, 155; prueba_140_dia; `RATON_LIMPIO` |
| R2 | El recuadro solo informa: `desacoplar()` con razón, aviso en `pedidoVentana`, `pintarObjeto` y `ObjetoMision.lua` leen `alfaLleva` | Acciones del recuadro (de 18) en que los botones no lo siguen: 6 → 0 (quietos con `ui.combat = hide` por decisión, contado aparte) | pasos 3–6 de prueba_177; `prueba_170_recuadro` con `BANCO_TODOS=1` sin cambio en «Ahora» |
| R3 | A media luz con el recuadro (visual: foto antes) | Saltos de lugar al terminar una pelea en que cerraste: 1 → 0 | paso 8: alfa 0,5 en pelea, 1 al pasar el ratón y al calmar; `BLOQUEOS_BANCO` igual |
| R4 | Textos: ayuda nueva de «Dentro del recuadro de tu guía» (≈140 letras) en 10 idiomas, Novedades y CHANGELOG | Ayudas que contradicen lo que pasa: 2 → 0 | IDIOMAS AL DÍA, `notas_version.py --revisar`, `indice_ajustes.py`, prueba_letras |
| R5 | Sonda callada de la tecla. **Corregida:** la tarjeta del detalle hace `clickbutton` sobre el mismo botón (`Rastreador.lua:1453-1454`; `SecureTemplates.lua:557-564` no mira si se ve) y daría falsos «sí». La tarjeta anota su clic en su PreClick (`o.alfaClic = GetTime()`); el PostClick ignora `abajo` y lo que llegue a menos de 0,2 s de ese clic; `aplica = GetBindingKey("CLICK <boton>:LeftButton") ~= nil` | La tecla funciona con el recuadro cerrado: desconocido → «sí» | paso 9: `Click()` con el botón guardado marca «sí»; un clic de la tarjeta no marca nada |
| R6 | La tarjeta de raros no manda a un botón escondido (`motor/Alfa/Rares/Toast.lua:257-261`) | Textos que nombran un botón guardado: 1 → 0 | paso 10; prueba_124 sigue pasando |
| R7 | Plan B, solo si T4 dice que la tecla no llega: guardados = a la vista con `SetAlpha(0)` y `EnableMouse(false)`, puestos fuera de pelea | Paredes invisibles nuevas: 0 → 0 | prueba_177 con `BOTONES_PLAN_B=1` y barrido del ratón |

KPI de estabilidad del frente: bloqueos del juego por los botones 0 → 0 (`BLOQUEOS_BANCO` en cada paso con pelea y la
sección 2 de `leer_juego.py`).

**Los cinco modelos**
- **Korzybski:** tres mapas (`Capa.lua:106-107`, `Interfaz.lua:94-96`, `Options.lua:477`) dicen que los botones van con
  la guía; el territorio los suelta. El banco tampoco sabe si una tecla llega a un botón escondido: eso lo dice T4.
- **Feynman:** «un botón de acción solo se puede esconder cuando no estás peleando; el recuadro, siempre. Así que los
  botones hacen lo que hace el recuadro y, si estás peleando, lo hacen al terminar, ahí mismo».
- **Marks:** con su recuadro cerrado, Toxic se queda sin ningún botón del paso a la vista, y en mazmorras sin lista (él
  esconde el seguimiento del juego). Por eso: la tecla debe seguir (T3/T4), la tarjeta de raros no puede mandarlo a un
  botón escondido (R6), la lista en mazmorras la da la mejora 4, y hay una decisión para él sin tecla (pregunta 1).
- **Munger:** se haría peor con un Show en pelea (bloqueo), alfa 0 con ratón (pared), botones hijos del recuadro
  (recuadro protegido) o dos dueños. El diseño evita las cuatro y `prueba_170_azar` hace tronar la cuarta.
- **Buffett:** dentro: Lua de Alfa, banco, orden de eventos (`PLAYER_REGEN_DISABLED` llega antes del bloqueo), `SetAlpha`
  no protegido. Fuera: lo que hace el cliente con `CLICK` sobre un botón escondido y el código restringido. Por eso sonda
  y plan B, y nada de × segura.

**Riesgos:** (1) que el cliente no mande la tecla a un botón escondido (S1; de eso ya dependen `AlfaStepButton` desde la
1.5.0 y el de apuntar desde la 1.7.0) → R5 y R7; (2) un lector de `IsShown()` olvidado → la lista de arriba y las
revisiones de encimados de `prueba_170_azar`; (3) un aviso del recuadro que se pierda → `aplicarVista` revisa
`dentro.marco:IsVisible()`; (4) un Show/Hide en pelea por un camino nuevo → una sola función y `BLOQUEOS_BANCO`; (5)
quien usaba los botones sueltos con el recuadro cerrado los pierde → nota de versión y ayuda; (6) fotos de
`regresion.py` cambian → `--aceptar` una por una.

---

## Frente P — Pestañas a tu manera

**Fórmula del problema**
- **Proceso:** leer lo que dice el grupo entre todo lo demás del chat.
- **Síntoma:** General recibe 48 tipos y 11 canales; lo del grupo se pierde. El juego sí deja hacer una pestaña solo del
  grupo, pero la ventana nueva trae 8 tipos de fábrica que hay que quitar uno por uno. Hay dos ventanas hechas a mano,
  «Clan» y «Hermandad», cerradas y vacías. Alfa no crea ni ofrece pestañas.
- **Evidencia (H):** `FCF_OpenNewWindow(nombre, noDefaultChannels)` (`Mainline/FloatingChatFrame.lua:706-756`); el
  «Nueva ventana» del jugador hace eso más `FCF_CopyChatSettings` (`GameDialogDefs.lua:1123-1157`); tope de 10
  (`ChatConstantsDocumentation.lua:214`); `FCF_Close` → `HideUIPanel` (l.1779), que se niega en pelea a un addon
  (`UIParentPanelManager.lua:852-858`) **sin `ADDON_ACTION_BLOCKED`**: solo `DisplayInterfaceActionBlockedMessage`
  (`ChatFrameUtilOverrides.lua:3-11`), que `Errores.lua:622-680` no escucha; al entrar, una ventana oculta fuera del dock
  se cierra y se vacía (l.484-540); `YOU_CHANGED` regresa canales de zona a General (`ChatFrameOverrides.lua:53-75`); solo
  los susurros hacen parpadear la pestaña (`ChatFrameUtil.lua:1064-1074`); un `/cast` escrito corre antes de leer la
  caja activa (`ChatFrameEditBox.lua:250-251, 295-296`).
- **Impacto:** juega en grupo casi a diario con desconocidos; leer al grupo cuesta. Hecho mal sería peor: «acción
  bloqueada» en pelea, la caja de escribir que se esconde a media frase, o mensajes que no salen en ningún lado.
- **Solución actual y límite:** a mano, ≈12 clics más el nombre (hasta 17). Sin plantillas, nada reacciona al grupo, y
  cerrar una ventana le borra lo que recibía (por eso las dos quedaron vacías).
- **Hipótesis (I):** es de forma, no de capacidad. El juego ya reparte por tipo, también en mazmorras; falta un camino de
  1–2 clics y algo que se acuerde del grupo. **S:** que dejó «Clan» y «Hermandad» por lo largo del camino y no porque no
  le sirvieran (pregunta 6).

**Opciones**

| Opción | Qué es | A favor | En contra | Riesgo |
|---|---|---|---|---|
| **1. Pestañas del juego con plantillas; «Grupo» se ofrece una vez y se queda (recomendada)** | Alfa sigue el camino del «Nueva ventana» del juego, limpio, y agrega solo los tipos de la plantilla | Es del juego: se guarda, sobrevive a /reload, reparte en mazmorras; desde el siguiente inicio de sesión Alfa ya no está en medio | **No es literal:** «Grupo» se ve aunque estés solo | Bajo-medio, solo la primera sesión |
| 2. Igual, pero «Grupo» viene y va | Se crea al entrar en un grupo y se cierra 2 min después de salir | Es literalmente lo pedido | El doble de estados; cada grupo la crea de nuevo («recién hecha» cada vez, se vacía); cerrarla en pelea se niega y mueve las pestañas de lugar | Medio |
| 3. Ventana propia de Alfa | Un marco que copia lo del grupo | Control total | Duplica el chat, flota, sin caja segura, textos secretos en mazmorras | Alto (descartada) |
| 4. Solo una guía | Lya explica los clics del juego | Cero riesgo | No resuelve nada | — |

**La recomendada, en palabras claras.** *Dicho arriba porque no es literal:* la opción 1 pregunta una vez y deja «Grupo»
fija, porque cerrarla sola se niega en pelea y mueve tus pestañas de lugar. Si la quieres como pediste (viene y va), es
la pregunta 2.

- **Dónde:** clic derecho en cualquier pestaña → una sola línea de Alfa (`AlfaMenuLinea`), «Alfa: nueva pestaña ›», que
  abre un `K.Menu` con las plantillas que te faltan. La fila «Una pestaña solo para tu grupo» de Ajustes > Comodidades >
  Tu chat abre **ese mismo menú**. Y `/alfa pestanas`. *Corrección de la revisión:* sin ventanita «Mis pestañas» ni
  comandos aparte; «quitar» y la sonda van dentro del menú.
- **Plantillas (copian, General no cambia):** Grupo (PARTY, PARTY_LEADER, RAID, RAID_LEADER, RAID_WARNING,
  INSTANCE_CHAT, INSTANCE_CHAT_LEADER); Hermandad (solo con `IsInGuild()`); Susurros (solo con `whisperMode = inline`);
  Canales (los de `GetChannelList()` menos el canal oculto de Alfa); Botín (LOOT, MONEY, CURRENCY); «A tu manera»
  (casillas dentro del mismo menú: grupo, hermandad, susurros, gente cerca, canales, botín y dinero; nombre «Mi chat», que
  se cambia con el «Cambiar nombre» del propio juego). *Corrección:* se quita la «regla del solo destino»: las plantillas
  traen 2 grupos o más y nunca la disparaban (`Shared/ChatFrame.lua:245-265`), y agregarle CHANNEL a una pestaña le metía
  canales que nadie pidió.
- **Crear:** fuera de pelea, sin nadie escribiendo y sin arrastrar ventanas; `FCF_OpenNewWindow(nombre, true)`,
  `FCF_CopyChatSettings` y los grupos de la plantilla. Si no hay lugar (`FCF_CanOpenNewWindow()` falso), lo dice una vez
  («No hay lugar para otra pestaña: cierra una») y **no reintenta**; solo espera por pelea o caja abierta. Si la ranura
  es del juego (`IsBuiltinChatWindow`), no crea. Anota el nombre y la letra de la ranura (tu «Clan») para devolverlos.
- **Estilo «im»:** al crear «Grupo», una línea en la fila y en el aviso: «Para escribirle al grupo empieza con /p; si
  no, sale en /decir».
- **«Grupo» la primera vez:** con `pestanaGrupo` (prendido de fábrica), la primera vez que estés en un grupo y no
  tengas ya una ventana con PARTY, un solo aviso en un momento tranquilo (`N.AlLibre`, `sirve` mientras sigas en grupo):
  «¿Te abro una pestaña solo para tu grupo? Ahí ves solo lo que dice tu grupo; General sigue igual.» [Ábrela] [No,
  gracias]. «No» no vuelve a preguntar.
- **«Déjalo como estaba»:** cierra solo lo que hizo Alfa y aún lleva su nombre, y devuelve nombre y letra a la ranura.
- **Si cierras en pelea una pestaña que Alfa hizo en esta sesión:** el juego puede negarlo; un `hooksecurefunc("FCF_Close")`
  lo termina al acabar la pelea con `frame:Hide()` y lo anota.
- **Medir bloqueos de verdad:** canario T10 en `Errores.lua` (tipo «silencioso» en `AlfaNucleoDB.errores.bloqueos`).

**Piezas**

| # | Pieza | KPI base → meta | Prueba |
|---|---|---|---|
| P0 | Banco del chat (B-3, B-4) | Funciones del chat que el banco imita: 0 → las ≈25 y las 3 reglas que usa el diseño | `prueba_177_chat_banco.lua` |
| P1 | Núcleo: plantillas, condiciones, copia de letra y fondo, canal oculto fuera, diario por personaje (`N.DatosPersonaje("chat")`) | Clics para una pestaña solo de grupo: ≈12 + nombre → 2 (o 1 con «Ábrela») | `prueba_177_pestanas.lua`: cada plantilla con exactamente sus tipos, General igual, sin lugar = un aviso, pelea y caja abierta esperan; falla con HEAD |
| P2 | Entradas: línea del menú de la pestaña, fila de Ajustes, `/alfa pestanas`, acción del buscador (`O.Accion`). Foto antes | Líneas de Alfa en el menú de la pestaña: 1, aunque otros módulos sumen la suya | menú simulado; `prueba_botones`; `prueba_letras`; `galeria177_pestanas.lua` |
| P3 | «A tu manera» dentro del menú | Las casillas dan los tipos exactos | `prueba_177_pestanas.lua` |
| P4 | «Grupo» la primera vez (variante 1; la 2 solo si Toxic la elige) | Preguntas por «Grupo»: ≤1 por personaje, nunca en pelea ni con la caja abierta | tres grupos seguidos = 1 pregunta; «No» la apaga; tras `BANCO_RECARGA` sigue y no pregunta |
| P5 | «Déjalo como estaba», cierre negado terminado tras la pelea, canario T10, guardián en `trampas.py` | «Déjalo como estaba» fiel: 0 → 4 de 4 escenas | `prueba_177_pestanas_volver.lua`; `trampas.py` falla con un `HideUIPanel` nuevo |

KPI del frente: bloqueos (visibles + silenciosos) por las pestañas 0 → 0 en T5 y en 7 días; mensajes del grupo que salen
en «Grupo» y en General: 100 % y 100 %; canal oculto de Alfa en alguna pestaña: 0; pestañas abandonadas nuevas: 0, y
«Grupo» abierta con sus tipos a los 7 días (`leer_juego.py`); tirones al crear: 0 cuadros > 10 ms.

**Los cinco modelos**
- **Korzybski:** el mapa es el código del juego y el banco; el territorio es Forever con su chat guardado. Solo el
  territorio dice cuántas ventanas reserva, su `chatStyle` y si /cast y el cierre en pelea se portan como se leyó: T2 y
  T5 van antes.
- **Feynman:** una pestaña es una de 10 ventanas con una lista de tipos. El juego reparte, guarda y rehace; Alfa solo
  arma la lista una vez, fuera de pelea y sin que estés escribiendo.
- **Marks:** la primera pestaña pisa el nombre de tu «Clan» cerrada (se anota y se devuelve); copiar duplica lo del
  grupo en General (nada se pierde); mover canales no se sostiene (el juego los regresa al cambiar de zona); en «im»,
  escribir sin /p sale en /decir.
- **Munger:** fallaría creando mientras escribes, en pelea, metiendo el canal oculto, moviendo tipos o llenando tus 10
  ventanas. Y fallaría **sin verlo** si el bloqueo silencioso no se anota: de ahí el canario.
- **Buffett:** dentro: el camino exacto del «Nueva ventana» del juego, `Menu.ModifyMenu` como en otros 4 menús, los
  patrones de Alfa. Fuera: ventana propia, tocar la caja de escribir, rehacer la configuración del chat.

**Riesgos:** contaminación en la misma sesión (cerrar en pelea, o abrir «Configuración del chat» desde el menú de esa
pestaña en pelea) → T5, el gancho y nada en pelea; el menú de todas las pestañas lleva la línea de Alfa (`MENU_FCF_TAB`
se pone para todas, l.546) → T5 lo prueba en General; estilo «im» → aviso de /p; ranuras reservadas distintas → no se
crea sobre una ventana del juego; funciones sin documentar (`AddChatWindowMessages`) → si faltan, se apaga callada
(regla 8); nombres de canales de zona en Forever → escena de T5; imitar mal en el banco → P0 con su propia prueba.

---

## Frente G — Cuadritos que se distinguen

**Fórmula del problema**
- **Proceso:** ver de un vistazo quién es quién en el grupo y cómo va su vida (los marcos de Curación vienen prendidos y
  esconden los del juego).
- **Síntoma:** «Se ven muy parecidos; con 20 personas todo se vería igual» (Toxic, 13/12).
- **Evidencia (H):** el color sale solo de `UnitClass` (`Color.lua:193-209` → `porClase`, 144-163), clase × 0,5 + 0,04
  (`Marcos.lua:558-563`); de fábrica `activo = true` y `ocultarBlizzard = true` (`Marcos.lua:45-48`). ΔE00 mínimo entre
  clases 11,5; dentro de la misma clase, 0. Con su mezcla: 72–73 % de los grupos de 5 con dos cuadritos idénticos; 13 de
  190 pares iguales en `/alfa curacion prueba20`. La identidad del grupo **no es secreta** según la documentación
  (`SecretPredicatesDocumentation.lua:130-133`; solo comparar unidades se restringe en mazmorras, 120-123).
- **Impacto:** sus compañeros cambian en cada mazmorra; el color es la referencia rápida. Hoy, con dos cazadores (la
  clase que más le toca), tiene que leer nombres. Para quien cura con Alfa es peor. Curación viene prendida: cualquier
  cambio llega a todos, Toxic incluido.
- **Solución actual y límite:** «Por clase» con Apagado/Normal/Vivo. Por construcción, dos de la misma clase son iguales;
  «Vivo» deja el nombre del sacerdote a 1,71:1 sin separarlos.
- **Hipótesis (I):** la llave del color es la clase (9 valores): por el principio del palomar se repite. El banco no lo
  podía ver (8 de 9 clases con el mismo color). La salida es cambiar la llave a la persona sin perder la familia de color.

**Opciones**

| Opción | Qué es | A favor | En contra | Riesgo |
|---|---|---|---|---|
| **1. Cada quien su tono dentro de su clase (recomendada)** | Cada clase tiene sus tonos; el primero de la clase lleva el de siempre, el segundo otro; la llave es la persona | 0 % de grupos de 5 con dos iguales (hoy 72–73 %); conserva «por clase» (pedido del 24/11); sin ajustes ni mensajes | Los tonos 2.º–4.º se parecen menos a su clase; con 5+ de una clase se repite; cuidar perjuicios y daltonismo | Medio-bajo |
| 2. Seña por lugar | Número o acento según party1..4 | El lugar nunca es secreto | La seña se muda de persona cuando alguien sale (`SecureGroupHeaders.lua:213`); compite con el borde de perjuicio | Medio |
| 3. Solo subir el color | Vivo o color completo | Cambiar números | No separa a dos de la misma clase; el nombre pierde contraste | Alto de no resolver |
| 4. Paleta libre por persona | Hasta 40 colores y la clase en un lomo | Mayor distancia | Arcoíris; pierde «por clase»; peor para daltonismo | Alto de rechazo |

**La recomendada, en palabras claras.** Cada clase tiene varios tonos de su color. El primero que llega lleva el de su
clase y el segundo de esa clase otro tono. Nadie cambia de tono mientras siga en el grupo, y tú siempre llevas el primero
del guerrero. En la mazmorra se ve igual que afuera. **Lo que hay que decirle claro:** con 5 o más de una clase, dos
comparten tono (nunca en la misma columna de banda), y tras un /reload los tonos se vuelven a acomodar en el orden del
grupo, así que a alguien le puede cambiar.

Cómo se asigna (`src/Alfa_Curacion/Tonos.lua`, nuevo): llave `UnitGUID`; tú el 1.º; quien entra, el libre más bajo de
su clase; del 5.º en adelante, el menos usado y, en banda, uno que nadie use en su columna; se libera al salir y se
recuerda 30 min; nada en SavedVariables. *Corrección de la revisión:* si el GUID llega secreto o nil (en JcJ puede no
llegar: `UnitTokenPvPRestrictedForAddOns`), la llave es la ficha de la unidad (`partyN`/`raidN`) mientras el grupo no
cambie; el color de hoy queda solo si tampoco hay clase legible. Solo cambian colores (`SetStatusBarColor`,
`SetVertexColor`), permitidos en pelea y con secretos.

**La tabla de tonos se rehace con reglas más estrictas** (corrección de la revisión; la Propuesta A del diseño es solo el
punto de partida y **no pasa** las reglas corregidas):

| Regla | Qué pide | Propuesta A hoy |
|---|---|---|
| R1 | Nombre blanco a 3,0:1 o más | 3,17 (hoy 3,47: es un retroceso pequeño) |
| R2 | Nada chillón (máx − mín de canales ≤ 0,68) | pasa |
| R3–R5 | Lejos de los rojos de peligro, de la franja roja y del gris de Muerto | pasa |
| R6 | No tapar los bordes de perjuicio (≥ 13, normales y de daltonismo) | pasa (13,0) |
| **R7** | Daltonismo **entre los 36 tonos**, meta fijada antes de optimizar: ≤ 15 % de grupos de 5 con un par < 5 para deutan, protan y tritan; con `nucleo.daltonico`, una tabla aparte (escalones de luz u Okabe-Ito) | **no pasa**: protan 40 %, mínimos 0,8 y 0,9 |
| **R8** | Cada tono más cerca de **su clase de hoy** (con la misma intensidad) que de cualquier otra, con 3 de margen | **no pasa**: 11 de 36 quedan más cerca de otra clase de hoy |
| **R9** | El 1.er tono a ΔE00 ≤ 10 del color de hoy | **no pasa**: brujo 25,3, druida 22,3, mago 17,8 |

Si con 4 tonos no cabe, se usan 3 por clase, o el modo se llama «Por clase, con tonos» y se enseña con la muestra. Si R7
no se alcanza, se le dice claro a Toxic que para daltónicos ayuda poco.

**Maquetas que se le enseñan antes** (se copiarán a `docs/notas-1.7.7/`; todas dicen «MAQUETA (no es el juego)»):
- `analisis-1.7.7/w2/maqueta-w2-grupo5.png`: dos grupos como los suyos (dos cazadores con veneno y un paladín bajo de
  vida; él con otro guerrero y un chamán con magia), en Hoy, A y B.
- `analisis-1.7.7/w2/maqueta-w2-prueba20.png`: los 20 del modo prueba en Hoy, A, B y A con deuteranopía.
- `analisis-1.7.7/maqueta-grupo5.png`, `maqueta-banda20.png` y `maqueta-banda20-deutan.png` (del informe 2): las opciones
  de partida, para que vea por qué se descartan el arcoíris y la seña por lugar.

Las de w2 se **regeneran con la tabla corregida** antes de enseñarlas; las de hoy sirven para la idea, no para elegir
colores. Después de su elección, `galeria177_cuadritos.lua` fotografía los marcos reales (5 y 20; Apagado, Normal y
Vivo; daltonismo).

**Piezas**

| # | Pieza | KPI base → meta | Prueba |
|---|---|---|---|
| G1 | Tabla de tonos con R1–R9 corregidas e intensidad por croma con la luz fija; `tools/tonos.py --revisar` en `prueba.py` | Grupos de 5 con dos iguales (ΔE00 < 5): 72–73 % → 0 %. Bordes de perjuicio: 13,0 → ≥ 13 | `tonos.py --revisar` falla si un tono rompe una regla |
| G2 | Quién lleva qué tono (`Tonos.lua`), con la llave de respaldo | Cambios de tono de alguien que sigue en el grupo: — → 0 con entradas, salidas y combate | mundos de 5, 10, 20 y 40 con `BANCO_RECARGA=2` |
| G3 | Pintar con el tono: barra, hueco, modo prueba, «Así se ven» (guerrero, guerrero, mago) | Pares iguales en prueba20: 13 → 0 (prueba de humo) | reescribir a conciencia `prueba_138_curacion.lua` (243-246, 384-391, 445-446): que pida reglas, no la fórmula vieja |
| G4 | Respaldo y sonda callada T6 | Veces que la identidad llegó secreta: desconocida → 0 | con `SECRETOS_PRENDER`: cero errores, tu tono igual |
| G5 | Banco que ve el problema (B-5) | Escenas que distinguen «dos cazadores» de «cazador y mago»: 0 → 1 | `prueba_177_cuadritos.lua` falla con HEAD (`falla_antes.py`) |
| G6 | Maquetas antes y fotos después | Decisión de Toxic: pendiente → elegida | galería sin errores; `regresion.py --aceptar` solo con su sí |
| G7 | Textos: ayuda de «Color de la barra», nota de versión, manual | — | IDIOMAS AL DÍA, `notas_version.py --revisar`, prueba_letras |

KPI de banda (corregido): con bandas de 20 al azar con su mezcla, pares casi iguales por banda 22,55 → ≤ 1,5, y 0 en la
misma columna; con 40, 94,8 → ~11,6. Contraste mínimo del nombre ≥ 3,0:1 (Normal) y ≥ 2,9:1 (Apagado y Vivo). Errores y
bloqueos de Curación 0 → 0. Y el KPI que manda: «se distingue cada uno» — Toxic dice «sí» después de su siguiente
mazmorra.

**Los cinco modelos**
- **Korzybski:** el color es el mapa de la persona y tiene 9 valores para hasta 40. El banco era un mapa peor (8 clases
  del mismo color). La documentación dice que la identidad del grupo no es secreta, pero eso también es mapa: T6 lo
  confirma.
- **Feynman:** cada clase es una caja con varios crayones del mismo color. El primero que llega toma el de siempre, el
  segundo el de al lado, y nadie cambia de crayón mientras siga en el grupo.
- **Marks:** «subir el color» tapa el nombre y no separa a dos de la misma clase; una seña por lugar se muda de persona;
  un tono nuevo puede esconder el borde de perjuicio (la D sin ajustar quedaba a 3,7) o dejar de decir la clase (R8).
- **Munger:** se arruinaría con un arcoíris, un tono que parezca «en peligro», uno que tape el perjuicio, alguien que
  cambie de color a media pelea o un secreto comparado. Cada caso tiene su regla o su escena.
- **Buffett:** dentro: `SetStatusBarColor` acepta secretos y la documentación exime al grupo. Fuera: `tintColor`,
  curvas con secretos. Margen: si algo falla, se ve como hoy.

**Riesgos:** más color que el apagado de la 1.3.7 → R2 y la maqueta; tonos 2.º–4.º que recuerdan a otra clase → R8
contra el color de hoy; reescribir a la ligera `prueba_138_curacion.lua` → que pida reglas; el banco (L) pesa más que el
addon (M) → si aprieta, primero G1–G3 y un G5 mínimo; tras /reload a alguien le cambia el tono → dicho de frente;
quien ya eligió Apagado o Vivo los verá distintos.

---

## Las 20 mejoras

Ninguna se cayó en la revisión en contra: 5 se quedan como estaban (4, 5, 8, 14, 19) y 15 se corrigen. Dos errores de
hoy que salieron en la revisión se integran dentro de una mejora (no suman número): el arreglo de `ChatFrame_OpenChat`
va en la 9 y el aviso falso de `RG.Pedir` en la 12.

| # | Mejora | Tema | KPI base → meta | Esfuerzo | Riesgo | ¿Tu sí? |
|---|---|---|---|---|---|---|
| 1 | «Mostrar más» que sí cambia el recuadro | seguir | Clics sin efecto: 100 % → 0 % | S | bajo | no |
| 2 | La historia sigue sola al tomar la siguiente | seguir | Clics para seguir la siguiente: ≥ 2 y una ventana → 0 | S | bajo | sí |
| 3 | «Ahora no» y un brillo que se calma | seguir | Latido: sin fin → ≤ 10 s; diálogos para apartar: 4 → 0 | S | bajo | sí |
| 4 | En una mazmorra, la lista de esa mazmorra | seguir | Tiempo sin lista a la vista: 100 % → 0 % | S | bajo | sí |
| 5 | Quién de tu grupo lleva tu misión | seguir | Veces que se dice con desconocidos: 0 % → 100 % de lo que el juego contesta | M | bajo | sí |
| 6 | Una sola voz cuando una misión queda lista | comunicación | Voces en Tranquilo: 2 → 1; fuera: 3 → 2 a la vista y 0 en la campanita | S | bajo | sí |
| 7 | La tarjeta del comerciante, una vez por rato | comunicación | Tarjetas en 45 min: 5 → ≤ 3; «¿Callo estos?» por ella: 1 → 0 | S | bajo | no |
| 8 | Al grupo, solo lo que les sirve | comunicación | Líneas al grupo de misiones que nadie más lleva: 100 % → 0 | S | medio | sí |
| 9 | «Busco grupo» que sirve sin hermandad (y abrir el chat por el nombre nuevo) | comunicación | Sin hermandad: imposible → 1 clic con enlace | S | bajo | no |
| 10 | Una sola salida para lo que Alfa escribe | comunicación | Escrituras fuera de la salida: 11 → 0 | M | bajo | no |
| 11 | Saber que tu grupo te escribió en otra pestaña | comunicación | Mensajes que llegan a una pestaña escondida sin señal: 100 % → 0 % | M | medio | sí |
| 12 | Pídesela, aunque no use Alfa | social | Pedidos a un desconocido desde Alfa: 0 → 1 clic | M | medio | sí |
| 13 | Lo de la red, solo cuando alguien te oye | social | Ofertas de red sin nadie que oiga: 4 lugares → 0 | M | bajo | no |
| 14 | «Cazaron juntos», al pasar el ratón | social | Veces que te lo recuerda: 0 → siempre que hay datos y nombre legible | S | bajo | no |
| 15 | Terminaron juntos: salir con un clic | social | Grupos de desconocidos con la oferta al terminar: 0 → 1 por grupo | S | medio | sí |
| 16 | Medir el recuadro en tu juego | medición | Controles del recuadro contados: 0 → ~12 | M | bajo | no |
| 17 | Un banco que juega como tú | medición | Combinaciones reales que el banco juega: 0 → la suya + 4 desconocidos | M | bajo | no |
| 18 | `/alfa confirmar` de la 1.7.7, sin pasar de cinco | medición | Puntos de la 1.7.7 confirmados: 0 → ≥ 4 de 5 en una semana | S | bajo | no |
| 19 | Una sola pregunta por misión de grupo | quitar | Tarjetas por misión de élite yendo solo: 2 → 1 | S | bajo | no |
| 20 | Quitar la sonda que ya contestó y un ajuste que nadie lee | quitar | Preguntas ya contestadas / claves muertas: 1 y 1 → 0 y 0 | S | bajo | no |

**Contradicciones entre veredictos, resueltas:**
- **9 contra 13** (el menú del recuadro): la 9 junta «Buscar quién la hace» y «Busco grupo» en una sola entrada; la 13
  quería dejarlas en gris. Decido la 9: la entrada única siempre funciona (al menos deja el texto en tu chat), así que
  nunca hay que ponerla en gris; «Buscar quién la hace» se va a Mi manada, donde sí va en gris cuando nadie oye (13).
- **18 contra «Para después»** (`ChatFrame_OpenChat`): la lista de descartadas lo dejaba para después; la revisión de la
  18 muestra que `ChatFrameUtil.OpenChat` existe siempre (`ChatFrameUtil.lua:448`) y que 5 lugares de Alfa fallan en
  silencio con la opción vieja apagada. Decido arreglarlo de raíz dentro de la 9 (S, sin riesgo).
- **6 contra 8 y 10** (mismo archivo): con la corrección, la 6 ya no toca `PartyChat.lua`; el orden queda 10 → 8.

### 1. «Mostrar más» que sí cambia el recuadro
- **Para el jugador:** «Mostrar más en el seguimiento» responde siempre: lo tocas y el recuadro se abre al momento. Tu
  vista de hoy no cambia hasta que lo toques.
- **H:** `compacto()` es verdadero si `ui.compact` es true (`Rastreador.lua:248-252`); el menú escribe
  `seguimientoCompleto = compacto()`, que ya era true (:579-580); la fila de Ajustes > Misiones hace lo mismo
  (`Pagina.lua:251-253, 372`); `ui.compact` solo se lee en :250. Toxic tiene los dos en true (informe 6 §7.4). El banco
  nunca prueba la mezcla (`recuadro170.lua:14-19`, `ruta170.lua:92-96`).
- **I:** dos interruptores nacidos en momentos distintos; el menú nunca supo del otro.
- **Fórmula:** proceso: pedir ver más desde el recuadro → síntoma: el clic no cambia nada → evidencia: H → impacto: un
  control muerto justo cuando quiso ver más → solución actual: apagar «Modo compacto» en Ajustes; límite: nada lo explica
  → causa: `ui.compact` manda sobre el que tocas.
- **KPI:** clics en «Mostrar más/menos» (menú y las dos filas) sin efecto: 100 % → 0 %. Se mide en el banco con
  `Rs.Compacto()` y los renglones (`R170C`); en el juego, con la cuenta de la mejora 16 (un clic repetido en el mismo
  minuto es la señal de que no respondió).
- **Korzybski:** la etiqueta promete «Mostrar más»; en su recuadro manda un ajuste que no está tocando.
- **Feynman:** dos interruptores para la misma luz y siempre gana el que no tocas.
- **Marks:** *corregido:* sin migración ni pregunta. Prender «Mostrar más» (en el menú o en las filas) apaga
  `ui.compact`; así no se le cambia la vista a nadie hasta que toque, y no se borra su señal de que quiso ver más.
- **Munger:** una opción que no hace nada enseña a ignorar el menú; la guardia es probar la combinación, no el ajuste suelto.
- **Buffett:** código propio, sin API del juego. «Modo compacto» se queda con la ayuda «Apagado, “Mostrar más” manda»;
  quitarlo con migración, solo si Toxic lo pide.
- **Archivos:** `Rastreador.lua:579`, `Rutas/Pagina.lua:251-253, 372`, `motor/Alfa/UI/Options.lua:458` (ayuda),
  `tools/indice_ajustes.py`, `tools/textos.py generar`. Coordinar con R (mismo archivo).
- **Banco:** `prueba_177_mostrar_mas.lua` con su combinación: menú y fila de Ajustes cambian `Rs.Compacto()` y pintan
  más renglones. Falla con HEAD.
- **Juego:** con el recuadro abierto, «Mostrar más» saca más renglones al momento; luego dice «Mostrar menos». *Se
  siente cuando abra el recuadro: hoy lo tiene cerrado.*

### 2. La historia sigue sola al tomar la siguiente
- **Para el jugador:** si sigues una misión que elegiste, la entregas y tomas la siguiente de la misma historia, la
  flecha la sigue sola. Si no la tomas, una línea te dice cuál sigue. Alfa nunca toma una misión por ti ni te abre el
  recuadro si lo cerraste.
- **H:** al entregar, `Seguida.lua:134-145` llama a `quitar()` (82-101) y vuelve a la guía de antes; `Ch.Siguientes`
  ya existe (`Cadenas.lua:66-78`) y casi no se usa; «Sigue la cadena» se recortó en la 1.5.6 por ruidoso
  (`Cadena.lua:296-300`). **Corrección:** `Se.Seguir` llama a `M.Empezar()` (:126) → `N.EmpezarRuta`, que pone
  `ui.shown = true` y cierra ventanas (`Nucleo.lua:231-249`; su comentario, :221: «nunca por un avance automático»).
- **I:** `Seguida.lua` (1.7.1) se pensó para una misión suelta.
- **Fórmula:** elegir una misión y seguir la historia → al entregar, Alfa vuelve a la guía de antes → H → 2 clics o más y
  una ventana por cadena, con la flecha en otra cosa → volver a elegirla en «Mis misiones»; límite: abrir Alfa → falta el
  eslabón entre `Seguida` y `Cadenas`.
- **KPI:** clics para seguir la siguiente: ≥ 2 y una ventana → 0 si la tomas en 2 min. Cuenta local «la historia siguió
  sola» frente a los clics en renglones (`N.Uso`).
- **Korzybski:** para el registro cada misión es suelta; para el jugador es un capítulo.
- **Feynman:** terminas un capítulo y Alfa cierra el libro aunque te acaban de dar el siguiente.
- **Marks:** con `Se.Seguir(nueva, nil, { solo = true })` solo cambia la flecha: no toca `ui.shown` ni cierra ventanas;
  la guía de abajo sigue siendo la de antes de la primera.
- **Munger:** guardia nueva: nunca `N.EmpezarRuta` fuera de un clic (se revisa con grep).
- **Buffett:** dos funciones propias que ya existen. S.
- **Archivos:** `src/Alfa_Rutas/Seguida.lua`, `Rastreador.lua` (línea «Sigue: X»), `prueba_171_seguida.lua` si espera la
  vuelta.
- **Banco:** `prueba_177_cadena.lua`: seguir 204, entregar, tomar 574 → la sigue; con `ui.shown=false`, sigue en false;
  con una ventana de Alfa abierta, sigue abierta. Falla con HEAD.
- **Juego:** elegir una misión que abra otra, entregarla y tomar la siguiente: la flecha la sigue; el recuadro cerrado
  sigue cerrado.

### 3. «Ahora no» para el objeto que empieza una misión, y un brillo que se calma
- **Para el jugador:** el botón late unos segundos y luego queda con el borde quieto. En el menú ⋯ del recuadro, «Ahora
  no: <objeto>» pasa al siguiente sin abrir la misión, y «Ver lo que dejaste para después (N)» lo devuelve.
- **H:** latido en bucle sin fin (`Botones.lua:713-737`); el PostClick con cualquier botón llama a `Em.Usado`
  (:833-838); `used` solo se limpia cuando el objeto sale de las bolsas (`Empieza.lua:115`); 4 objetos así en su bolsa.
- **I:** el latido se pensó para un objeto recién recogido, no para uno que se queda días.
- **Fórmula:** recoger botín mientras sigues misiones → late sin fin, solo se quita usándolo → H → algo que siempre late
  enseña a no mirar lo que late → usarlo, apagar la opción o `ui.reduceMotion`; límite: no hay «ahora no» → diseño para
  lo recién recogido.
- **KPI:** latido: sin fin → ≤ 10 s; diálogos para apartar 4 objetos: 4 → 0. En el banco se envuelven
  `Latido:Play/Stop`; en el juego, `N.Uso` del «Ahora no».
- **Korzybski:** el latido dice «haz esto ya»; el territorio es «aquí tienes una opción».
- **Feynman:** te ofrecen una misión y solo puedes decir que sí.
- **Marks:** *corregido:* solo la forma (b), en el menú del recuadro, sin atributos seguros nuevos: el clic derecho sigue
  usando el objeto como en las bolsas. Con R, el botón se va con el recuadro: hoy él no lo vería.
- **Munger:** fallaría sin vuelta atrás: por eso `Em.Volver()`.
- **Buffett:** una opción de menú, un temporizador (`N.Una`) y reusar `Em.Usado`. S.
- **Archivos:** `Botones.lua` (`Bt.Brillo`), `Empieza.lua` (`Em.Volver`), `Rastreador.lua:574-583` (menú), textos en 10
  idiomas. Junto con R.
- **Banco:** `prueba_177_ahora_no.lua`: a los 10 s ya no late; «Ahora no» pasa al segundo; `Em.Volver` lo devuelve; el
  clic de siempre queda igual. Falla con HEAD.
- **Juego:** con el recuadro abierto: late y se calma; «Ahora no» pasa al siguiente. *Visual: va en la hoja de fotos.*

### 4. En una mazmorra, la lista de esa mazmorra
- **Para el jugador:** si escondes el seguimiento del juego y el de Alfa se guarda solo en mazmorras, al entrar vuelve el
  del juego con solo las misiones de esa mazmorra; al salir, se esconde otra vez.
- **H:** `Juego.lua:171-186` esconde `ObjectiveTrackerFrame` siempre con `qol.hideQuestTracker`; `ui.instance` viene en
  «hide» (`Interfaz.lua:27-29`); la ayuda dice «el de Alfa ya te dice lo que sigue» (`Opciones.lua:223-224`);
  `qol.instanceTrack` filtra la lista del juego (`MisionesMazmorra.lua:3-6`). Toxic: `hideQuestTracker` true, 5
  mazmorras en 22 días.
- **I:** dos ajustes buenos por separado dejan un hueco juntos.
- **Fórmula:** mazmorra con misiones → ninguna lista a la vista → H → no ve qué le falta donde más importa → abrir la guía
  a mano; límite: hay que saberlo cada vez → ningún ajuste mira al otro.
- **KPI:** tiempo dentro sin lista a la vista: 100 % → 0 % cuando al recuadro lo escondió `ui.instance` (y, con su sí,
  también cuando lo cerró con la ×). Sonda callada al entrar.
- **Korzybski:** la ayuda es el mapa; adentro el de Alfa se esconde.
- **Feynman:** dos personas se reparten un trabajo y se van a la misma hora.
- **Marks:** con su estado de hoy (cerrado con la ×) la regla base no le cambia nada: por eso la pregunta 5. Respeta
  `adentroAbierto` (si abres el recuadro adentro, el del juego se vuelve a esconder) y `mando()`. Con R, los botones del
  paso también se van en la mazmorra: la lista del juego trae sus propios botones de objeto (S).
- **Munger:** mostrar en pelea es bloqueo: va con `N.FueraDeCombate`, como hoy (`Juego.lua:188-196`).
- **Buffett:** reusa `MisionesMazmorra.lua`. S.
- **Archivos:** `Comodidades/Juego.lua` (`aplicarSeguimiento`), `Opciones.lua:223-224` (ayuda con `renombrar_texto.py`).
- **Banco:** `prueba_177_mazmorra_lista.lua`: adentro `ObjectiveTrackerFrame:IsShown()`, afuera escondido, en pelea
  espera. Falla con HEAD.
- **Juego:** entrar a una mazmorra con una misión de ella: se ve la lista del juego con solo esas.

### 5. Quién de tu grupo lleva tu misión, aunque no use Alfa
- **Para el jugador:** en grupo, el renglón de cada misión en «Mis misiones» dice «también la lleva …» cuando alguien
  del grupo la tiene. Si el juego no lo dice claro, no se dice nada.
- **H:** lo del grupo solo lo llena otro Alfa (`RutaGrupo.lua:339-345`, `Pagina.lua:312-315`); `Pv.QuienLleva` ya
  existe pero solo con la red (`Previas.lua:170-176`); el juego lo sabe (`C_QuestLog.IsUnitOnQuest`,
  QuestLogDocumentation.lua:1066-1079) y Alfa lo pregunta en 3 copias con guardas distintas (`Grupo.lua:190-198` → nil,
  `MapaGrupo.lua:91-98` → false, `Previas.lua:272-290` con freno > 60).
- **I:** lo del grupo se armó sobre la red; el dato del juego quedó en copias sueltas.
- **Fórmula:** abrir «Mis misiones» en grupo de desconocidos → no dice quién la lleva → H → lo más abierto (39 de 42) se
  calla donde él juega → solo con otro Alfa; límite: casi nunca → base de la red, no del juego.
- **KPI:** de tus misiones que alguien del grupo lleva, veces que Alfa lo dice: 0 % → 100 % de lo que el juego contesta
  sin secreto; 0 «también la lleva» falsos en el banco. En el juego, sonda T8.
- **Korzybski:** un «sí» del juego no prueba que el juego sepa: pregunta de control con una misión que no existe.
- **Feynman:** basta un sí o un no por compañero, en **una** función `Cl.QuienLleva` (true, false o nil) en
  `motor/Alfa/Base/Cliente.lua`, con una sola guarda; cada uso decide qué hacer con nil, para que MapaGrupo no cambie.
- **Marks:** es la base de 8, 12 y 15; va primero.
- **Munger:** caché por grupo (`UNIT_QUEST_LOG_CHANGED`, `GROUP_ROSTER_UPDATE`); un nombre secreto no se concatena ni se
  compara (adentro, el renglón no se pinta); la línea pasa por `K.Encajar` o va en la ayuda al pasar el ratón.
- **Buffett:** la misma API y el mismo patrón que `tiene()`. M.
- **Archivos:** `Cliente.lua` (nueva), `Previas.lua:170-176`, `Grupo.lua:190-198`, `MapaGrupo.lua:91-98`,
  `Previas.lua:272-290`, `Pagina.lua:89-103`.
- **Banco:** `prueba_177_quien_lleva.lua` con `GRUPO_DESCONOCIDOS`: party1 y party3 la llevan, party2 secreto, party4 «sí
  a todo»; solo se nombra a party1 y party3; las tres copias dan lo mismo que hoy. Falla con HEAD.
- **Juego:** en un grupo de desconocidos con una misión común, «Mis misiones» dice quién.

### 6. Una sola voz cuando una misión queda lista
- **Para el jugador:** en «Tranquilo» te lo dice solo la línea del chat. Fuera de Tranquilo, la línea y el aviso con
  «Llévame a entregarla», y la campanita no repite lo que ya viste.
- **H:** el aviso lleva `menor = true` «1.5.9: en Tranquilo solo el renglón del chat» (`ListaAviso.lua:91-94`), pero
  `menor` lo manda a la campanita (`Momentos.lua:1594-1625`); `aTuChat` escribe sin `N.Visto` (`PartyChat.lua:203-206`);
  el aviso sale 0,8 s después (`ListaAviso.lua:126`) y no se avisan las misiones de tu ruta (:59). **Corrección:** el
  aviso lleva `sirve = "rutas.listas"` y la campanita lo quita sola al entregar (`Momentos.lua:689-714`): no «se llena».
- **I:** la línea (motor) y el aviso (Rutas) no comparten el «ya lo dije».
- **Fórmula:** completar metas → el mismo hecho sale 2–3 veces mientras no entregas → H → atención gastada en lo repetido
  → el suceso evita dos avisos iguales; límite: no mira el chat → registros separados.
- **KPI:** voces por misión lista: Tranquilo 2 → 1; fuera, 3 → 2 a la vista y 0 en la campanita (banco con
  `BANCO_MOMENTOS = true`).
- **Korzybski:** un hecho dicho tres veces se lee como tres hechos.
- **Feynman:** en Tranquilo, `ListaAviso` no llama a `M.Aviso`.
- **Marks:** fuera de Tranquilo se queda el aviso (trae el botón); lo que cambia es que al caducar no va a la campanita si
  su texto ya salió en el chat (`N.YaSeVio` con la línea que PartyChat anota con `N.Visto`). En grupo, la línea al grupo
  es para los demás. PartyChat no cambia de orden.
- **Munger:** fallaría callando todo; solo se salta lo que ya salió a la vista.
- **Buffett:** `N.Suceso/N.Visto/N.YaSeVio` ya existen. S.
- **Archivos:** `ListaAviso.lua`, `Momentos.lua`, una línea `N.Visto` en `PartyChat.lua` (sin cambiar su orden).
- **Banco:** `prueba_177_una_voz.lua`: solo, con y sin Tranquilo, cuenta chat + avisos + campanita. Falla con HEAD (3 y 2).
- **Juego:** en Tranquilo, completar una misión fuera de tu ruta: solo la línea del chat.

### 7. La tarjeta del comerciante, una vez por rato
- **Para el jugador:** «Lo que llevas vale…» sale la primera vez; vuelve si pasaron 20 min, si traes algo nuevo para
  vender o si cambias de comerciante a subasta.
- **H:** cada `MERCHANT_SHOW` empieza una visita (`AlVender.lua:154-167`); prioridad «importante», Tranquilo no la frena
  (`Momentos.lua:1594`); 5 tarjetas el 12/12 entre 19:43 y 20:28 y «¿Callo estos?» a las 19:50 (B16).
- **I:** «una por visita» no previó volver al pueblo muchas veces seguidas.
- **Fórmula:** ir y venir al comerciante → la tarjeta en cada visita → H → cerró con la X tres veces en 7 min → apagar
  todo o callar Comercio; límite: todo o nada → visitas seguidas no pensadas.
- **KPI:** tarjetas por 45 min con lo mismo en la bolsa: 5 → ≤ 3; +1 cada vez que entra algo nuevo; «¿Callo estos?» por
  ella: 1 → 0 (`momentos.recientes` con `leer_juego.py`).
- **Korzybski:** la primera vez es noticia; la quinta en 45 min es eco.
- **Feynman:** te dicen cuánto vale tu mochila cada vez que entras, aunque saliste hace cinco minutos.
- **Marks:** *corregido:* el criterio es «objetos nuevos» (conjunto de ids de comerciante, subasta y oficio), no «valor
  +25 %» (un cambio de precio de la subasta la dispararía sin que juntara nada). El valor **no** está en la ventana del
  comerciante: con una tarjeta callada, «Vender lo del comerciante» sigue a un clic como pista (`N.Pista`).
- **Munger:** que pregunte «¿Callo estos?» es la señal de que costó más de lo que valía.
- **Buffett:** una condición con la hora y los ids de la última. S.
- **Archivos:** `src/Alfa_Comercio/AlVender.lua`.
- **Banco:** `prueba_177_comerciante.lua` con reloj fiel: 5 visitas en 45 min → ≤ 3; una visita con un objeto nuevo →
  sale. Falla con HEAD.
- **Juego:** vender, salir y volver a los 5 min: no sale; cazar y volver con botín: sí.

### 8. Al grupo, solo lo que les sirve
- **Para el jugador:** con «Contarle a mi grupo…» prendido, al grupo solo sale lo de misiones que alguien más también
  lleva; lo tuyo solo sale en tu chat. Si el juego no sabe, como hoy.
- **H:** `callarAlGrupo()` solo calla si todos tienen Alfa (`PartyChat.lua:191`); en grupo todo va por `SendChatMessage`
  (:208-237); `decir` no recibe la misión (:239-245). Toxic tiene `party.chat`, `chatOnlyNeeded`, `chatHideOthers` en
  true y `partyChatTold = true`.
- **I:** el filtro se pensó para no repetir entre Alfas, no para que cada línea sirva. Con 33 misiones en un día en grupo
  serían 66–99 líneas (cálculo, no medido).
- **Fórmula:** cumplir metas en grupo → al chat del grupo sale todo → H → desconocidos leen su diario y lo pueden
  silenciar (regla 3) → apagar `party.chat`; límite: todo o nada → filtro de Alfas.
- **KPI:** líneas al grupo de misiones que nadie más lleva: 100 % → 0, sin bajar las compartidas. Contadores locales en
  `Medidas.lua` (al grupo, solo a ti, no se supo).
- **Korzybski:** «nadie la lleva» puede ser «el juego no sabe»: con secreto o nil, como hoy (regla 8).
- **Feynman:** una pregunta a `Cl.QuienLleva` (5) por línea.
- **Marks:** nada nuevo sale al grupo; solo sale menos. «¡Misión completada!» usa a quien la llevaba al quedar lista.
- **Munger:** fallaría callando sin decirlo: el texto del ajuste cambia a «… de las misiones que también llevan».
- **Buffett:** un filtro con una API ya usada. S.
- **Archivos:** `PartyChat.lua` (la cola guarda su misión), `Options.lua:835-847`, `Medidas.lua`. Va después de la 10.
- **Banco:** `prueba_177_chat_grupo.lua`: 5 misiones, party1 solo la 601 → solo la 601 al grupo; con secreto, como hoy.
  Falla con HEAD.
- **Juego:** en grupo, el grupo ve solo la común y tú todas en tu chat.

### 9. «Busco grupo» que sirve sin hermandad
- **Para el jugador:** «Busco grupo para esta misión» (menú del recuadro y clic derecho del registro) deja escrito en tu
  caja «Busco grupo para [misión] (nivel 37). ¡Susúrrame!» con su enlace. Tú eliges el canal y das Intro. Con hermandad,
  también va al tablón; con alguien de la red que te oiga, también a «Cazan contigo».
- **H:** las dos entradas terminan en «Necesitas una hermandad» (`Manada.lua:186-192` → `Tablon.lua:166`);
  `Bu.EscribirEnChat` ya existe pero a 4 clics y sin enlace (`Buscador.lua:238-253`). **Error de hoy agregado:** 5
  lugares usan solo `ChatFrame_OpenChat` (`Nucleo/Comandos.lua:251`, `Buscador.lua:251`, `Manada/Util.lua:446`,
  `Fichas.lua:1507` sin pcall, `Pendientes.lua:73`), que solo existe con `loadDeprecationFallbacks`
  (`Deprecated_ChatFrame.lua:4, 74`); `ChatFrameUtil.OpenChat` existe siempre (`ChatFrameUtil.lua:448`).
- **I:** «Busco grupo» nació para el tablón y «Escribirlo en mi chat» llegó después en otra ventana.
- **Fórmula:** pedir ayuda en una élite → sin hermandad, un «no» → H → el botón de lo que más hace con desconocidos no
  sirve → «Cazan contigo» escondido; límite: 4 clics y sin enlace → nunca se conectaron.
- **KPI:** clics desde la misión hasta el anuncio con enlace en tu caja, sin hermandad: imposible → 1. Lugares que abren
  el chat solo por el nombre viejo: 5 → 0.
- **Korzybski:** el texto no trae canal: tú ves el encabezado y decides; si Alfa pusiera «/1», el tipo quedaría marcado
  por Alfa.
- **Feynman:** pedir ayuda es dejar un texto con la misión enlazada donde la gente lo vea.
- **Marks:** *corregido:* una sola entrada en el menú del recuadro; «Buscar quién la hace» se va a Mi manada. Habrá más
  anuncios suyos, pero siempre los manda él.
- **Munger:** *corregido:* sin `N.FueraDeCombate`: abrir la caja es una respuesta a su clic y no es protegido; esperar
  dejaría el clic sin respuesta. La guardia es que nunca se manda solo.
- **Buffett:** reusa `Bu.TextoChat`, `Bu.EscribirEnChat` y el enlace de PartyChat. S.
- **Archivos:** `Manada.lua:186-192`, `Buscador.lua:238-253`, `PartyChat.lua:118-130` (exponer el enlace),
  `Rastreador.lua:726-735`, los 5 lugares de `ChatFrame_OpenChat` (`ChatFrameUtil.OpenChat` primero).
- **Banco:** `prueba_177_busco_grupo.lua` con `IsInGuild` falso: `OpenChat` recibe texto y enlace, también en pelea; con
  B-9 (opción vieja apagada) el texto igual queda escrito. Falla con HEAD.
- **Juego:** clic derecho en una misión de élite del registro: el texto queda en la caja.

### 10. Una sola salida para lo que Alfa escribe
- **Para el jugador:** si escribes «/alfa …» en una pestaña, la respuesta sale ahí. Lo de tus misiones cuando vas solo
  podrá ir a la pestaña que elijas con las de P. Sin elegir, General, como hoy.
- **H:** 11 lugares escriben directo a `DEFAULT_CHAT_FRAME` (`Perfiles.lua:407, 596, 628, 643`; `Manada.lua:237, 292`;
  `Nucleo/Comandos.lua:170`; `Medidas.lua:599`; `Seguro.lua:363`; `motor/Alfa/Base/Comandos.lua:69`;
  `PartyChat.lua:204`) más `B.Escribir` (`Varios.lua:24`). El juego pasa la caja al comando
  (`ChatFrameEditBox.lua:271`), así que `B.CorrerComando(msg, caja)` sabe la ventana con `caja.chatFrame`.
- **I:** costumbre; casi todos son respuestas a comandos.
- **Fórmula:** Alfa escribe en tu chat → todo cae en General → H → la pestaña de P no recibe lo de Alfa y una respuesta
  pedida en otra pestaña no se ve → `N.Imprimir`; límite: 11 se lo saltan → costumbre.
- **KPI:** escrituras fuera de la salida: 11 → 0, con guardián en `revisar.py`.
- **Korzybski:** no siempre se sabe dónde escribiste (macro, botón): entonces General.
- **Feynman:** `N.Escribir(texto, { para = respuesta | misiones })`.
- **Marks:** *corregido:* en grupo lo de sus misiones ya llega a «Grupo» como PARTY de verdad; esta mejora solo cambia el
  eco cuando va solo y las respuestas a /alfa. El destino «misiones» lo elige P (una casilla de su plantilla), no hay
  opción nueva aquí. Vale sobre todo por estabilidad y como base de P.
- **Munger:** solo `AddMessage` en ventanas abiertas; nunca reemplazar el de una ventana del juego.
- **Buffett:** código propio. M, riesgo bajo.
- **Archivos:** `Varios.lua:20-25`, `PartyChat.lua:203-206`, los 7 archivos de H, `tools/revisar.py`. Va antes de la 8.
- **Banco:** `prueba_177_salida.lua`: `SlashCmdList.ALFA("ayuda", caja)` con `caja.chatFrame = ChatFrame3` → responde en
  la 3. Falla con HEAD. Guardián: un `AddMessage` nuevo hace fallar `revisar.py`.
- **Juego:** un `/alfa` escrito en otra pestaña contesta ahí.

### 11. Saber que tu grupo te escribió en otra pestaña
- **Para el jugador:** cuando te escriben en una pestaña que no ves, sale sobre ella un puntito con el número. Se borra
  al abrirla, no tapa el nombre y no toma el clic.
- **H:** el juego solo hace parpadear con susurros (`ChatFrameUtil.lua:1064-1074`); las pestañas sin elegir bajan a 0,2
  de opacidad (`FloatingChatFrame.lua:20`); Alfa filtra líneas (`party.chatHideOthers`, prendido por Toxic; filtros en
  Charla, Conexiones, Canal y Red).
- **I:** el juego lo dejó solo para susurros para no llenar de parpadeos.
- **Fórmula:** estás en General o peleando y el grupo escribe en «Grupo» → ninguna señal → H → un «¿vienes?» sin leer →
  nada; límite: solo susurros → decisión del juego.
- **KPI:** mensajes que llegan a una pestaña escondida sin señal: hoy 0 pestañas así (todo va a General); con «Grupo»,
  100 % → 0 %, y 0 clics atrapados (`/alfa raton`).
- **Korzybski:** *corregido:* un evento no es una línea a la vista; se cuentan las que entran con
  `hooksecurefunc(ventana, "AddMessage", …)` (solo suma, no lee ni reemplaza), así no cuenta lo que esconden los filtros.
- **Feynman:** un número por ventana que vuelve a 0 al mostrarla.
- **Marks:** solo cuenta si la ventana que ves no recibe también ese tipo (`ContainsMessageGroup`): si General muestra al
  grupo, no hay nada sin leer.
- **Munger:** el puntito no es hijo de la pestaña (se apagaría a 0,2): marco propio anclado a ella, con `K.SinRaton`.
- **Buffett:** `Chat.lua` ya dibuja sobre marcos del juego sin ratón. M.
- **Archivos:** `Comodidades/Chat.lua`, el archivo de pestañas de P.
- **Banco:** `prueba_177_sin_leer.lua`: 3 `CHAT_MSG_PARTY`, uno filtrado → «2»; con General mostrando PARTY → 0;
  `raton.lua` sin clics atrapados. Falla con HEAD.
- **Juego:** en grupo, con «Grupo» detrás de General, se ve el número. *Solo tiene sentido con P.*

### 12. Pídesela, aunque no use Alfa
- **Para el jugador:** si alguien del grupo lleva una misión que tú ya puedes tomar, sale en «Mis misiones» > «Misiones
  de tu grupo». Un clic en «Pedírsela» dice en el chat del grupo «¿Me compartes [misión]?». Sin ese clic, nada.
- **H:** el bloque solo sale con datos de otro Alfa (`Pagina.lua:312-315`); **error de hoy:** `RG.Pedir`
  (`RutaGrupo.lua:444-455`) manda un `3P` oculto a cualquier miembro y avisa «Le pediste a %s…» aunque no tenga Alfa;
  `porElJuego` ya sabe preguntar al juego en una tarea que cede (`Previas.lua:272-290`); mandar al grupo con un clic ya
  existe (Felicitar, `Dia.lua:250-256`); `SendChatMessage` es restringida y sus usos están revisados
  (`restringidas.json`).
- **I:** diseñado para dos Alfas; con un clic aplica la misma regla que Felicitar.
- **Fórmula:** un compañero lleva una misión que no tienes → el bloque no sale y el pedido no llega → H → pedirla es
  escribir a mano → plan de las previas tras «no pudo compartir»; límite: nada para el caso diario → base en la red.
- **KPI:** pedidos a un desconocido desde Alfa: 0 → 1 clic; en el juego, ≥ 1 «te la compartieron» la primera semana
  (sonda: `QUEST_ACCEPTED` de esa misión en < 3 min).
- **Korzybski:** «la lleva» no es «la puede compartir»: el texto pide, no promete.
- **Feynman:** se pregunta solo por las misiones de tu zona que ya puedes tomar (`AD.MisionesDeZona`), reusando
  `porElJuego` con esa lista.
- **Marks:** más mensajes suyos al grupo, pero uno por clic y por misión cada 30 s; nunca en pelea ni con el candado del
  chat.
- **Munger:** si `GetQuestLink(q)` da nil (misión que no tienes), título entre comillas, sin enlace hecho a mano; antes de
  ofrecer, pregunta de control con una misión de otra facción.
- **Buffett:** tarea que cede, envío con clic ya revisado, bloque que existe. M.
- **Archivos:** `RutaGrupo.lua` (`QueLleva`, `Pedir`), `Previas.lua`, `Pagina.lua:107-120`, `restringidas.json`.
  Depende de 5 o reusa `porElJuego` si la 5 se atrasa.
- **Banco:** `prueba_177_pidesela.lua`: paso 0, con HEAD `RG.Pedir` a party1 sin Alfa avisa «Le pediste…» (falla
  primero); después el renglón sale, el clic manda una línea con enlace o título, en pelea espera, con Alfa se manda el
  `3P` como hoy.
- **Juego:** con un desconocido adelantado: «Pedírsela» y que pueda compartirla. *Uno de los cinco puntos a la vista.*

### 13. Lo de la red, solo cuando alguien te oye
- **Para el jugador:** si ningún otro jugador con Alfa te ha oído cerca, Alfa deja de ofrecer «Llamar a la manada»,
  «¿Nos cambiamos de plano?» y que Lya platique con una Lya que no está. En Mi manada los botones se quedan, en gris, con
  «Nadie con Alfa te oye ahora».
- **H:** `Gr.PuedeLlamar` es true con solo existir la función (`Grupo.lua:113-118`); `Ll.Llamar` avisa «Te aviso quién
  viene» sin saber si alguien oye (`Llamado.lua:61-74`); la plática de Lya no mira si hay otro Alfa (`EnGrupo.lua:88-93`);
  `R.UltimoOido()` cuenta la entrada al juego (`Red.lua:452-457`). Toxic: `manada.compartir` prendido, como mucho 2
  usuarios de Alfa en su facción.
- **I:** la red se pensó para muchos Alfas cerca.
- **Fórmula:** Alfa ofrece algo de la red → termina en nada → H → enseña a ignorar a Alfa → cada módulo explica el fallo
  después del clic; límite: tarde → no hay idea común de «nadie oye».
- **KPI:** ofertas de red mostradas sin nadie que oiga: 4 lugares → 0; vuelven solas al oír un mensaje real.
- **Korzybski:** «hay canal» no es «hay quien oiga».
- **Feynman:** *corregido:* Llamar y Plano usan `R.HayQuienCerca()` (un mensaje real de otro Alfa **en tu zona** en 10
  min; variable nueva, no `oidoEn`); la plática de Lya usa «hay un Alfa en tu grupo».
- **Marks:** cuando haya más Alfas, vuelven sin cambiar código.
- **Munger:** Mi manada no se toca (regla de 7 días de uso, van 3): botones en gris. El menú del recuadro lo resuelve la
  9 (una entrada que siempre sirve).
- **Buffett:** leer un dato que la red ya lleva. M.
- **Archivos:** `Red.lua` (`R.HayQuienCerca`), `Grupo.lua:113-155`, `Plano.lua:196-221`, `EnGrupo.lua:88-93`, botones de
  Mi manada.
- **Banco:** `prueba_177_red_vacia.lua`: 11 min sin red → la tarjeta de élite ofrece «Busco grupo», sin «¿Nos cambiamos
  de plano?», Lya sin plática; con `R.OirLobo()` en la zona, todo vuelve. Falla con HEAD.
- **Juego:** una tarde normal sin «Llamar a la manada» ni «¿Nos cambiamos de plano?».

### 14. «Cazaron juntos», al pasar el ratón
- **Para el jugador:** al pasar el ratón por alguien con quien ya estuviste en grupo, «Cazaron juntos hace 3 días (2
  veces)», con tu nota o estrellas. No sale para tu grupo de ahora, amigos ni hermandad.
- **H:** Companeros anota a cada miembro (`Companeros.lua:111-148`) y solo avisa al invitar (:361-380); no pone líneas en
  el cuadro (grep de `LineasUnidad`); tope de 2 líneas de Alfa (`Ganchos.lua:96-109`). Toxic: 68 compañeros, 7 repetidos.
- **I:** la otra puerta natural es el cuadro del ratón.
- **Fórmula:** te cruzas con alguien → Alfa sabe que cazaron juntos y no lo dice → H → la memoria no se ve cuando sirve →
  aviso al invitar; límite: solo si te invitan → pensado para la invitación.
- **KPI:** veces que te lo recuerda: 0 → siempre que hay datos y nombre legible; 0 en tu grupo de ahora, en pelea y en
  mazmorras.
- **Korzybski:** en mazmorras y pelea el nombre llega secreto: `issecretvalue` primero, y ahí no sale.
- **Feynman:** leer `Cp.De(nombre)` y una línea con `N.AgregarLinea`.
- **Marks:** entra en el tope de 2, después de lo de misiones (`B.ORDEN_GLOBO`).
- **Munger:** «tu grupo de ahora» con `UnitInParty`/`UnitInRaid` del `mouseover`, no con los datos de Companeros (3 s de
  retraso).
- **Buffett:** el patrón de Insignias y Reloj. S.
- **Archivos:** `Companeros.lua` (`Cp.AlCuadro`), `Ganchos.lua:102-107`.
- **Banco:** `prueba_177_cazaron_juntos.lua`: compañero guardado → 1 línea; en tu grupo → 0; nombre secreto → 0. Falla con
  HEAD.
- **Juego:** fuera de un grupo, pasar el ratón por alguien con quien ya cazaste.

### 15. Terminaron juntos: salir con un clic
- **Para el jugador:** cuando entregan la misión común y **dos minutos después** ya no les queda ninguna en común, un aviso
  con «Salir del grupo» y «Gracias y salir» (dice «¡Gracias por el grupo!» al grupo y te saca). Una vez por grupo; nada se
  manda solo.
- **H:** «¿Salir del grupo?» solo sale si el grupo se armó con la red (`CazanContigo.lua:585-598`, `grupoPara`);
  `LeaveParty` no lleva `HasRestrictions` (PartyInfoDocumentation.lua:484-487); Felicitar ya manda al grupo con clic.
- **I:** se ató a la red para no proponer dejar un grupo de siempre; el juego da otra señal.
- **Fórmula:** terminan, se despiden y salen → nunca sale la ayuda → H → el momento que más se repite sin ayuda → G5 de la
  1.7.0; límite: solo con la red → condición equivocada.
- **KPI:** grupos de desconocidos con la oferta al terminar: 0 → 1 por grupo; 0 con amigos, en mazmorras o en pelea.
- **Korzybski:** *corregido:* «0 en común ahora» tampoco es «terminaron»: en un pueblo de misiones llega a 0 un momento
  hasta que toman las siguientes. Se espera 2 min y que nadie tome otra común.
- **Feynman:** un grupo de desconocidos existe por lo que tienen en común.
- **Marks:** una vez por grupo, `sirve = 120`, `detalle = true` (menos es más).
- **Munger:** la salida con `N.Despues(0.5)` fuera de combate, para que la línea llegue; nunca dentro de una mazmorra.
- **Buffett:** G5 ya existe; cambia la condición. S.
- **Archivos:** `CazanContigo.lua:545-598`, `Cliente.lua` (`Cl.QuienLleva`), `restringidas.json`.
- **Banco:** `prueba_177_terminaron.lua`: entregar la 601 → a los 2 min, aviso; entregar y tomar los dos la 602 a los 30 s
  → nada; con un amigo o en instancia → nada. Falla con HEAD.
- **Juego:** al terminar un grupo de desconocidos, un solo aviso.

### 16. Medir el recuadro en tu juego
- **Para el jugador:** no cambia nada a la vista. Alfa anota en tu PC qué controles del recuadro usas, y
  `/alfa rendimiento` dice cuánto tarda en subir la cuenta y cuánto cuesta pintar.
- **H:** `Us.Clic` solo cuenta botones dentro de una página (`Uso.lua:107-115, 159-165`); el recuadro no usa `N.Uso`
  (grep: 0); `usados["ui.shown"]` = 93 escrituras que no son 93 cierres; el oído del registro espera 0,2 s
  (`Diario.lua:99`); el punto viejo «la cuenta sube en unos 3 s» es de `N.Confirmar` (`Rastreador.lua:4505-4511`).
- **I:** el recuadro es anterior a `N.Uso`.
- **Fórmula:** decidir qué quitar o mover del recuadro → no sabemos qué toca → H → decisiones sin datos (también las de
  R) → inferir de `ui.shown`; límite: no distingue → nadie los conectó.
- **KPI:** controles contados: 0 → ~12 sembrados (la ×, el menú y sus opciones, plegar, detalle, omitir, leer mi avance,
  renglón y los botones del paso). *Corregido:* segundos desde el texto de avance del juego (`UI_INFO_MESSAGE`, solo la
  hora) hasta el pintado, p50 y p95; aparte, de `UI_INFO_MESSAGE` a `QUEST_LOG_UPDATE` (lo del juego). Meta: lo de Alfa
  p95 ≤ 0,5 s; lo del juego solo se anota. Pintada p95 ≤ 2 ms.
- **Korzybski:** 93 cambios no son 93 cierres y el banco no es su PC.
- **Feynman:** sabemos que cierra el recuadro, no con qué botón.
- **Marks:** un `ui.shown` que no cambia no suma; sin nombres.
- **Munger:** no se quita con confianza lo que no se mide.
- **Buffett:** `N.Uso` y `Medidas.lua` ya existen. M.
- **Archivos:** `Rastreador.lua`, `Uso.lua:37` (`EXPLICITAS` + «recuadro»), `Medidas.lua`; los botones del paso se cuentan
  dentro del diseño de R; quitar el punto viejo y ajustar las pruebas que lo listan.
- **Banco:** `prueba_177_medir_recuadro.lua`: cada control suma; un `ui.shown` repetido no; las medidas existen. Falla
  con HEAD.
- **Juego:** una tarde, y `leer_juego.py` lista «El recuadro» como una página más.

### 17. Un banco que juega como tú
- **Para el jugador:** no cambia nada a la vista. Antes de que juegues, el banco juega con tus ajustes y con 4
  desconocidos sin Alfa.
- **H:** el banco nunca prueba su combinación (`recuadro170.lua:14-19`); las 6 cuentas de `cuentas/` son de las
  migraciones 0–5 (era 1.4.x) y no traen sus ajustes de hoy; no hay ayuda de grupo en `comun.lua`; 6 escenas simulan
  `IsUnitOnQuest` cada una a su manera.
- **I:** el banco se armó desde los valores de fábrica y lo social con la red.
- **Fórmula:** probar antes de que juegue → lo que falla solo se ve con su combinación o con desconocidos → H → llega a su
  juego con «todo bien» → escenas de fábrica; límite: nadie mira el conjunto → historia del banco.
- **KPI:** combinaciones reales que juega: 0 → la suya; en 30 min con desconocidos imprime MEDIDA DESCONOCIDOS (líneas al
  grupo de misiones solo tuyas, ofertas sin nadie que oiga, tarjetas repetidas, controles sin efecto).
- **Korzybski:** el banco juega de fábrica y con Alfas; él no.
- **Feynman:** probamos el carro con el asiento de fábrica.
- **Marks:** *corregido:* `cuenta_actual.lua` sale de `fixture_wtf.py` con el respaldo más reciente (B-7), o se ponen a
  mano los ajustes del informe 6; `GRUPO_DESCONOCIDOS` es una sola ayuda para P, G y las sociales (B-6).
- **Munger:** con `RUN_TIMERS` se esconden los frenos de 30 s y 10 min: `TIEMPO_CORTO` o `RELOJ_FIEL()`.
- **Buffett:** el mismo banco. M.
- **Archivos:** `comun.lua`, `ruta170.lua`, `fixture_wtf.py`, `prueba_177_como_tu.lua`, `prueba.py`.
- **Banco:** *corregido:* no es la puerta de las mejoras 1, 4, 6, 8, 13 y 19 (cada una tiene su prueba que falla
  primero); esta mide y falla si una cuenta sube respecto a la versión anterior.
- **Juego:** ninguna propia.

### 18. `/alfa confirmar` de la 1.7.7, sin pasar de cinco
- **Para el jugador:** lo que solo el juego puede confirmar se marca solo mientras juegas; casi todo callado.
- **H:** `solo` y `callado` (`Confirmar.lua:25-60, 135-152`), tope 5 (:122); Toxic tiene 11 puntos (3 sí, 2 no, 6 sin
  ver); el freno «sí a todo» (`Previas.lua:287`) muestra que `IsUnitOnQuest` no está probado.
- **I:** lo social de la 1.7.0 nunca se marcó porque pedía otro Alfa.
- **Fórmula:** jugar y confirmar lo nuevo → sin sondas, todo se supone → H → las mejoras 5, 8, 12 y 15 sobre un supuesto
  → la lista de la 1.7.2; límite: nada de lo nuevo y le sobran dos → no se cerró.
- **KPI:** puntos de la 1.7.7 confirmados: 0 → ≥ 4 de 5 en la primera semana en grupo; ningún «no» sin causa.
- **Korzybski:** que el banco pase no dice que el juego conteste igual.
- **Feynman:** *corregido:* cinco preguntas, todas `solo` o `callado`: quién lleva tu misión (con control), te
  compartieron lo que pediste, saliste del grupo al terminar, en una mazmorra se vio una lista, cuánto tarda la cuenta.
  Más `solo`: `loadDeprecationFallbacks` (T9) y «nadie te oyó en la sesión». «Busco grupo dejó el texto» sale de la
  lista: se arregla de raíz en la 9.
- **Marks:** salen G7 (mejora 20) y el punto viejo (16). A la vista van los de los pedidos y «Pídesela» (Frente T).
- **Munger:** solo sí, no y cuántos; nada en pelea.
- **Buffett:** el patrón de la 1.7.1 y la 1.7.2. S.
- **Archivos:** cada sonda en su módulo (`Cliente.lua`, `RutaGrupo.lua`, `CazanContigo.lua`, `Juego.lua`, `Rastreador.lua`),
  `Confirmar.lua`, `leer_juego.py`, `prueba_172_confirmar.lua`.
- **Banco:** `prueba_172_confirmar.lua` ampliada: cada punto se marca con su escena, sin nombres, y a la vista nunca más
  de 5.
- **Juego:** una tarde en grupo y `leer_juego.py --detalle`.

### 19. Una sola pregunta por misión de grupo
- **Para el jugador:** yendo solo, Alfa pregunta una vez «¿La haces o la saltas?»; con «La haré» no sale otra tarjeta de
  la misma misión.
- **H:** `preguntaGrupo` sale primero (`Rastreador.lua:2590-2606, 2696-2699`) y después `avisoElite`
  (`Grupo.lua:133-155`), que no mira la respuesta; las dos vienen de fábrica (`fabrica.json:28, 836`).
- **I:** la pregunta (1.5.1) se puso encima del aviso (1.2.9) sin conectarlas.
- **Fórmula:** misión de élite yendo solo → dos tarjetas para una decisión → H → se gasta la única sugerencia del
  recuadro → cerrar con la X; límite: la segunda no sabe de la primera → capas sin conectar.
- **KPI:** tarjetas por misión de élite yendo solo: 2 → 1.
- **Korzybski:** contestar no es despreciar el peligro: «es de élite» va en el texto de la misma pregunta.
- **Feynman:** `avisoElite` se salta las misiones con `Rs.RespuestaGrupo(q)`.
- **Marks:** «Llamar a la manada» sale de ahí; con alguien que oiga, puede ser un tercer botón de la única pregunta.
- **Munger:** la guardia vale también para la misión del paso siguiente (`Gr.Elite` mira live+1).
- **Buffett:** una línea. S.
- **Archivos:** `Grupo.lua:95-155`, `Rastreador.lua:2583-2606`. Después de 9 y 13; acordar orden con R.
- **Banco:** `prueba_177_una_pregunta.lua`: «La haré» y repintar → ninguna tarjeta más. Falla con HEAD.
- **Juego:** con el recuadro abierto, una élite yendo solo: una sola pregunta.

### 20. Quitar la sonda que ya contestó y un ajuste que nadie lee
- **Para el jugador:** deja de salir «NO: El buscador de grupos del juego…»: tu juego ya contestó.
- **H:** `GruposJuego.lua` (177 líneas, `Alfa_Manada.toc:62`) escucha (:146), registra `N.Confirmar` (:152-157) y
  `N.PorProbar` (:160); la promesa: «Si T4 dice que no, se quita» (`docs/notas-1.7.0/grupos.md:47`); `waitForGroup` solo
  está en `Grupo.lua:93` y `fabrica.json:666`.
- **I:** las versiones 1.7.3–1.7.6 fueron de rutas.
- **Fórmula:** mantener corta la lista → una pregunta contestada sigue preguntando → H → código y datos que no enseñan →
  nada lo quita → nadie cerró la duda.
- **KPI:** preguntas ya contestadas y claves muertas: 1 y 1 → 0 y 0; la lista pasa de 11 a 10.
- **Korzybski:** si Forever abriera el buscador, se notaría en el juego sin Alfa.
- **Feynman:** una sonda contestada sobra.
- **Marks:** *corregido:* las 9 entradas de `gruposJuego` van a la limpieza de datos muertos con respaldo
  (`AlfaRespaldosDB.limpieza`); si esa limpieza solo corre una vez (migración 11), es la **migración 15**, probada en
  `prueba_ajustes.lua` (3 fases).
- **Munger:** quitarlo del .toc y de las pruebas a la vez.
- **Buffett:** quitar código propio con sus pruebas. S.
- **Archivos:** `GruposJuego.lua` (se quita), `Alfa_Manada.toc:62`, `Grupo.lua:93`, `prueba_170_grupos_juego.lua` (se
  quita), `prueba_171_confirmar.lua:98-106` (quitar el bloque), `prueba_172_confirmar.lua` (otro ejemplo de «no»),
  `fabrica_quitadas.json`, textos sin uso.
- **Banco:** la lista de la escena 172 sin `manada.gruposJuego`; `fabrica.py` y `prueba.py` en «todo bien». Es limpieza:
  no aplica que falle con HEAD.
- **Juego:** el «NO» ya no sale.

---

## Las 20 mejoras de buildeo (21-40)

**Lo que Alfa ya tiene (H, el mapa corto).** *Talentos* (`src/Alfa_Builds/`): tu elección de objetivo, estilo y rama
(`Builds.lua:52-59`), «Aplicar» con vista previa que nunca quita talentos y espera el fin de la pelea
(`Builds.lua:312-389`), el árbol vivo de Forever (`Arbol.lua`, `T.Resolver` :345-400), 13 planes del guerrero con su
porqué (`Builds/Warrior.lua`) y 3 sin porqué para las otras clases; la página con «Pon ahora / Tu siguiente talento / Tus
puntos van por otro camino» (`Pagina.lua:186-262`), «Tu árbol», «Plan por nivel», «Equipo y estadísticas» (:723-990) y
«Compartir» (cadena ALFA1). *Hechizos e instructor:* hechizos nuevos al subir y «Actualizar mis barras» para rangos
(`Hechizos.lua`), misiones de clase con un aviso por escalón (`Avisos.lua:262-356`), la lista del instructor al visitarlo
(`Alfa_Inicio/Nivel.lua:186-280`), «Aprender todo» (`Alfa_Rutas/Entrenador.lua`), barras de actitud vacías
(`Comodidades/Formas.lua`), habilidad por arma (`Alfa_Inicio/Armas.lua`). *Equipo:* `N.Equipo` con pesos propios por
clase, rama y tramo (`Puntaje.lua`, `PesosAlfa.lua`), flecha verde, globo y «Ponte esto» (`Comodidades/Mejoras.lua`,
`Bolsas/Mejora.lua`), conjuntos con candado, «Lo mejor para tu nivel» (`Builds/Equipo.lua`) y tu pieza más floja
(`Builds/Floja.lua`, solo en la ficha). *Mazmorras:* lo que cae para ti (`ParaMi.lua`), la recomendada
(`Vista.lua:158-215`), consumibles, `Listo.lua`, botín del grupo. *Mascota:* `Domar.lua`, felicidad (`Lya/Mascota.lua`).

**Por qué estas 20.** Ninguna de las 20 mejoras ni de los frentes R, P y G del plan toca `Alfa_Builds`, `Armas.lua`, el
instructor ni la comparación de equipo (el plan solo usa `N.Uso` para el recuadro). En su juego (`leer_juego.py
--detalle`, 3 días): guerrero 37, un personaje; abrió Talentos 5 veces y tocó «Aplicar» 1; «Equipo y estadísticas»,
0 toques; 7 controles de Talentos sin tocar; `gear.spec` cambiado 1 vez. El informe no tiene sección de talentos ni de
equipo. Por eso estas 20 no agregan páginas: cierran lo que hoy queda a medias entre *aprender* y *usar* (golpe nuevo sin
barra, placas sin aprender, mejora que se atora), juntan lo repetido y miden por primera vez el buildeo. Está a 3
niveles de su salto más grande (Golpe mortal y placas al 40): varias apuntan ahí.

**Revisión en contra.** No se cayó ninguna. Se quedan como estaban 5 (23, 27, 29, 34 y 38 de la propuesta) y 15 se
corrigen. Tres parejas se juntan porque resolvían lo mismo: 24 + 25 (la misma tarjeta «otro camino»), 27 + 28 (la
habilidad con cada arma) y 39 + 40 (medir). Los tres lugares libres se llenan con lo que la revisión encontró: el error
de las placas sin aprender (aquí la 29), «Ponte esto» que conoce el arma de tu plan (la 26, separada de la insignia) y lo
que tus oficios te pueden hacer (la 38). Quedan **20**.

| # | Mejora | Tema | KPI base → meta | Esfuerzo | Riesgo | ¿Tu sí? |
|---|---|---|---|---|---|---|
| 21 | La habilidad nueva, a tu barra (si el juego no la puso) | hechizos | Golpes activos nuevos sin casilla al minuto: se mide con la sonda → 0 | S | bajo | no |
| 22 | Lo que llega en tus próximos niveles | talentos | Niveles hacia adelante que Alfa describe: 0 → 3 + el hito del 40 | S | bajo | sí |
| 23 | Lo que tu clase te debe | talentos | Habilidades de misión de clase que te faltan y Alfa calla: todas pasado el margen → 0 | S | bajo | no |
| 24 | Tus puntos van por otro camino: dos salidas | talentos | Clics de Alfa de «otro camino» a plan puesto: sin camino → 1 (gratis) o 2 (reiniciar) | M | medio | sí |
| 25 | Tu arma y tu plan, de acuerdo | armas | Desacuerdos arma-plan sin decirse: 100 % → 0 % | S | bajo | no |
| 26 | «Ponte esto» conoce el arma de tu plan | equipo | Ofertas de arma que el plan no usa, sin decirlo: 100 % → 0 % | S | bajo | no |
| 27 | Tu habilidad con cada arma | armas | Ranuras vigiladas 1 de 3 → 3 de 3; ofertas con habilidad baja que lo dicen 0 % → 100 % | S | bajo | no |
| 28 | «Ponte esto» con «Esta no», sin atorarse | equipo | Mejoras ofrecidas tras ignorar una: 1 de 3 → 3 de 3 | S | bajo | no |
| 29 | Placas y malla, solo si ya las aprendiste | equipo (error) | Ofertas de placas sin saber Placas: 100 % al 40 → 0 % | S | bajo | no |
| 30 | Al subir de nivel, lo que ya te puedes poner | equipo | Piezas que se vuelven usables al subir y se ofrecen: 0 → todas | S | bajo | no |
| 31 | Una sola decisión de con qué rama se compara | estadísticas | Decisiones de rama invisibles: 1 → 0; «Activo» falso posible → nunca | S | bajo | sí |
| 32 | La velocidad del arma cuenta para golpes del arma | estadísticas | Diferencia entre 2,0 s y 3,6 s de igual DPS: 0 % → el % de la cuenta escrita | M | medio | no |
| 33 | Una sola lista de mejoras, la honesta | equipo | Búsquedas que contestan «qué sigue»: 2 → 1 con los mismos pesos y filtro | M | bajo | sí |
| 34 | «Prepárame» pasa por tu instructor | mazmorras | Planes con rangos sin entrenar que no pasan por él: 100 % → 0 % | S | bajo | no |
| 35 | La mazmorra recomendada pesa lo que cae para ti | mazmorras | Equipo en la cuenta de la recomendada: no cuenta → cuenta (si ya está cargado) | S | medio | no |
| 36 | En la tirada, «para ti» sin pasar el ratón | mazmorras | Gestos para saber si una tirada es mejora: 1 por objeto → 0 | S | bajo | sí |
| 37 | Piedra de afilar o contrapeso antes del jefe | mazmorras | Entradas con piedra en las bolsas y arma sin nada, sin decirlo: 100 % → 0 % | S | bajo | no |
| 38 | Lo que tus oficios te pueden hacer | oficios | Mejoras que puedes crear con tus oficios, sin mencionarse en Equipo: todas → 0 | M | medio | sí |
| 39 | Quitar el «Abrir» repetido y un nombre para la ventana | quitar | Botones de Talentos que repiten otra acción: 4 → 0 | S | bajo | no |
| 40 | Medir el buildeo en tu juego | medición | Cifras de talentos y equipo en el informe: 0 → 4 + 5 | M | bajo | no |

**Orden y cruces, resueltos:**
- **31 antes que 32:** las dos tocan las flechas de mejora; primero que la rama sea la correcta, luego medir la
  velocidad contra esa rama. Si no, el antes y el después se mezclan.
- **29 antes que 30:** la oferta al subir de nivel necesita saber si ya aprendiste Placas; 30 enlaza con 22 («Aprende
  Placas con tu instructor»).
- **25 y 26:** la 25 es la insignia y la revisión al cambiar de arma; la 26 es el texto de la oferta y del globo. Un solo
  dato (`b.armas` contra lo que tienes en las manos), dos lugares, ninguna voz de más.
- **40 primero, en silencio:** da la base de las demás. Cuando una mejora cita «la cuenta de la 40», es una medida
  secundaria: la principal siempre es una prueba del banco que falla con HEAD.
- Ninguna pisa a las 1-20 ni a R, P y G: no tocan el recuadro, el chat ni el grupo salvo la 36, que solo agrega una línea
  propia al cuadro de botín que ya existe y no escribe al grupo.

### 21. La habilidad nueva, a tu barra (si el juego no la puso)
- **Para el jugador:** cuando un talento o tu instructor te dan un golpe nuevo y no queda en ninguna barra, Alfa te ofrece
  «Ponerla en mi barra» en una casilla vacía, con tu clic y fuera de pelea. Si el juego ya la puso, no dice nada.
- **H:** el plan dice del talento «Un golpe nuevo y fuerte para tu barra» (`Warrior.lua:54`, SPEAR = 1310222, :13); al
  aplicar, el aviso solo dice los rangos (`Builds.lua:287-307`). `Hechizos.lua:256-265` y `Formas.lua:259-289` ya traen
  `PickupSpell` + `PlaceAction`; `Formas.lua:61-66` ya llena las barras de actitud con Golpe mortal, Sed de sangre y
  Torbellino, pero no con SPEAR. `FindSpellActionButtons` solo se usa en `Combate/Rotacion.lua:117`. *Corrección:* el
  cliente trae `SPELL_PUSHED_TO_ACTIONBAR` (`referencia/.../SpellBookDocumentation.lua:896`,
  `IconIntroAnimation.lua:13-19`): el juego ya empuja algunos hechizos a la barra; el banco no lo imita.
- **I:** Talentos terminó en «comprar»; poner en la barra nunca fue de nadie. Supuesto: el juego no empuja cuando la
  barra está llena o la actitud es otra.
- **Fórmula:** aprender un golpe activo y usarlo → queda solo en el libro → H → un guerrero en grupo pelea sin su mejor
  golpe → arrastrarlo a mano; límite: saber que salió y, en guerrero, hacerlo en cada actitud → nadie revisa si quedó en
  una casilla.
- **KPI:** golpes activos nuevos sin casilla un minuto después. Base: la sonda callada en `/alfa confirmar` (¿el juego
  lo empujó?) da el número real; en el banco, 100 % porque no imita el empuje. Meta: 0, con un solo botón; 0 casillas
  ocupadas pisadas; 0 acciones en pelea.
- **Korzybski:** «Aprendiste 1 rango» es el mapa; el territorio es una barra donde el golpe no está (o sí, si el juego lo
  empujó: por eso la sonda).
- **Feynman:** un golpe solo sirve si se puede apretar; aprenderlo y tenerlo a mano son dos pasos.
- **Marks:** si Alfa la pone sola puede tapar lo que el jugador acomodó: solo casillas vacías, con su clic, y solo cuando
  el juego no lo hizo.
- **Munger:** se haría peor en pelea (bloqueo), pisando casillas o avisando de pasivos y de rangos que ya cubre
  `Hechizos.lua`. Todo eso queda fuera.
- **Buffett:** dentro: el libro, las casillas y `PlaceAction`, ya probados. Fuera: en qué tecla le gusta jugar.
- **Archivos:** `src/Alfa_Builds/Builds.lua` (alTerminar), `src/Alfa_Builds/Hechizos.lua`, `src/Alfa_Comodidades/Formas.lua`
  (sumar SPEAR y los golpes propios de Forever a sus listas), sonda en `/alfa confirmar` (`N.PorProbar{callado = true}`).
- **Banco:** `prueba_177_barra_nueva.lua`: guerrero 30 aplica dos talentos activos y uno pasivo → 1 oferta con 2
  nombres, 0 por el pasivo; con `SPELL_PUSHED_TO_ACTIONBAR` simulado para uno → solo se ofrece el otro; `PlaceAction`
  solo en vacías y nada con `InCombatLockdown`. Falla con HEAD.
- **Juego:** con el siguiente golpe activo, ver si el juego lo empujó (la sonda lo anota); si no, tocar el botón y
  encontrarlo en la barra.

### 22. Lo que llega en tus próximos niveles
- **Para el jugador:** en la tarjeta de Talentos, una línea: «Al 40: Golpe mortal, Placas en tu instructor y unos X de
  oro para entrenar (y tu montura)». Sabes a qué juntar oro y qué piezas no vender.
- **H:** *corrección:* `Nivel.lua:186-204` ya guarda todo lo que el instructor muestra, con el nivel (`s.l`) y el costo
  (`s.c`), también lo futuro si se ve «No disponible»; `Nv.Instructor(nivel, desde)` (:243-258) acepta cualquier rango
  pero nadie la llama hacia adelante; `Nivel.lua:300-322` ya pide una vez prender el filtro. La tarjeta solo dice un
  talento con «Llega en el nivel %d» (`Pagina.lua:253`). `Coleccion.lua:776-840` ya dice «Llega al nivel 40… junta el
  oro» para la montura. Los planes de Armas nombran el talento del 40 (`Warrior.lua:59`, :221).
- **I:** el instructor se pensó como «lo de hoy». Lo de adelante ya está guardado si el jugador lo vio; no hace falta
  VMaNGOS (riesgo legal y datos que pueden no coincidir con Forever).
- **Fórmula:** planear los siguientes niveles → lo grande se descubre al llegar → H → llega al 40 sin oro o vende placas
  que en 3 niveles serían mejora → el filtro «No disponible» a mano; límite: Alfa no lo cambia → nadie llama
  `Nv.Instructor` hacia adelante.
- **KPI:** niveles hacia adelante que Alfa describe. Base 0. Meta 3 niveles + el hito del 40, en una línea; 0 páginas y 0
  avisos nuevos. Sin datos del futuro guardados, la línea manda a la pista del filtro que ya existe. Antes, leer con
  `leer_juego` si su guerrero ya tiene hechizos con `l > 37` guardados.
- **Korzybski:** el instructor muestra lo que su filtro deja ver; no es la lista de lo que viene.
- **Feynman:** para planear hacen falta dos números por nivel: qué llega y cuánto cuesta. Alfa ya los tiene guardados.
- **Marks:** si crece a lista vuelve el ruido; y con la montura de `Coleccion` serían dos voces del oro del 40: una sola
  línea con el total.
- **Munger:** se haría peor con costos inventados, datos de webs o un aviso extra al subir.
- **Buffett:** dentro: lo guardado del instructor y la tarjeta que ya existe. Fuera: lo propio de Forever que no ha visto.
- **Archivos:** `src/Alfa_Inicio/Nivel.lua` (`Nv.Proximos(n)` sobre `Nv.Instructor`), `src/Alfa_Builds/Pagina.lua` (una
  línea), `src/Alfa_Enciclopedia/Coleccion.lua` (leer el oro de la montura).
- **Banco:** `prueba_177_proximos.lua`: guerrero 37 con visita guardada que incluye el 38-40 → la línea nombra Golpe
  mortal, Placas y un costo; sin lo guardado → la pista del filtro. Falla con HEAD. Lo visual se enseña antes.
- **Juego:** leer la línea del 40; al llegar, comparar con el instructor real y anotarlo en `/alfa confirmar`.

### 23. Lo que tu clase te debe
- **Para el jugador:** si te falta una habilidad que se gana con una misión de clase (para el guerrero, Actitud rabiosa al
  30), Talentos lo dice en una línea con «Llévame», hasta que la tengas.
- **H:** un aviso al subir por escalón con `MARGEN = 10` (`Avisos.lua:262-275`, :272), condición `r.min > lv - MARGEN`
  (:333) y decisión por «hecha o llevas» (:336-338), no por si sabes el hechizo. `Avisos.lua` no usa `IsSpellKnown`; sí
  `Listo.lua:95-104` y `Domar.lua:65-69`. `nombrePremio` sabe si el premio enseña (:279-300).
- **I:** la regla mira misiones, no lo que te falta. Riesgo: con un premio que es objeto, la línea saldría siempre: solo
  premios de hechizo (`enseña = true`).
- **Fórmula:** conseguir habilidades de misión de clase → a los 10 niveles Alfa deja de mencionarla → H → un guerrero sin
  Remolino ni Ira rabiosa → el aviso único; límite: si lo cerraste, se pierde → se decide por la misión, no por el
  hechizo.
- **KPI:** habilidades de misión de clase por debajo de tu nivel que no sabes y Alfa calla. Base en el banco: guerrero 41
  sin Actitud rabiosa → 0 menciones; en su juego, desconocida (decisión 18). Meta: 0, una línea en la tarjeta, sin chat
  ni avisos.
- **Korzybski:** «ya te la dije al 30» no es «ya la tienes».
- **Feynman:** importa si sabes el hechizo, no si una vez sonó un aviso.
- **Marks:** druidas y chamanes tienen varias: solo la más baja que falte, una a la vez.
- **Munger:** se haría peor repitiendo el aviso al subir. Va dentro de la página.
- **Buffett:** dentro: los datos de misiones y el libro. Fuera: misiones de Forever sin premio en los datos: se callan.
- **Archivos:** `src/Alfa_Builds/Avisos.lua` (Mc, sin `MARGEN` para esta línea), `src/Alfa_Builds/Pagina.lua`.
- **Banco:** `prueba_177_clase_debe.lua`: guerrero 41 sin el hechizo → 1 línea; con él → 0; premio objeto → 0; en pelea,
  sin cambios. Falla con HEAD.
- **Juego:** si no tiene Actitud rabiosa, ver la línea y seguir el «Llévame». Si ya la tiene, no ve nada.

### 24. Tus puntos van por otro camino: dos salidas
- **Para el jugador:** si pusiste tus puntos a tu manera, la tarjeta te da dos salidas: «Seguir desde mi árbol» (gratis:
  arma un plan que respeta lo que tienes y sigue con el plan de Alfa más parecido) y «Llévame a reiniciar» (te lleva a tu
  instructor; cuesta lo que pida el juego). Después del reinicio, la tarjeta ya dice «Aplicar N puntos».
- **H:** el estado desviado reemplaza a «Pon ahora» (`Pagina.lua:216-231`); con los puntos en otra rama ya ofrece «Seguir
  un plan de <tu rama>» (:220-228); con puntos libres pasa sola a «Aplicar N puntos» (:233-243). `S.ExportarActual`
  existe (`Compartir.lua:9`, :56) y lo importado se guarda como plan con tope de 12 (:21, :94, :106-107).
  `llevarAlInstructor` e `instructorCerca` ya están (`Avisos.lua:80-130`). `ConfirmTalentWipe`: 0 usos en `src/` y
  `motor/`.
- **I:** la 24 y la 25 de la propuesta resolvían el mismo estado de la misma tarjeta: dos botones que compiten se vuelven
  una tarjeta con dos salidas, la gratis primero.
- **Fórmula:** cambiar de plan con puntos ya gastados → la tarjeta dice qué hacer sin ayudar → H → con 3 o más puntos
  fuera, Talentos deja de servir → exportar, editar e importar, o buscar al instructor; límite: nadie lo sabe hacer →
  plan importado y plan de Alfa nunca se juntan.
- **KPI:** clics de Alfa desde «otro camino» hasta el plan puesto, solo en el caso *misma rama, 3 o más fuera*. Base: sin
  camino. Meta: 1 clic (gratis, `st.fuera = 0`) o 2 (reiniciar y Aplicar); 0 llamadas a `ConfirmTalentWipe`; 0 avisos
  nuevos.
- **Korzybski:** «fuera del plan» es el mapa de Alfa; para el jugador son sus talentos.
- **Feynman:** un plan es una lista ordenada de talentos; la tuya ya empezó, solo falta el resto.
- **Marks:** un plan desde su árbol puede ser peor: se llama «Tu plan (desde tu árbol)», no se recomienda, y es **uno
  solo por personaje que se reescribe** (nunca llena el tope de 12).
- **Munger:** se haría peor llamando el reinicio desde Alfa (gasto sin clic) o empujando a reiniciar. `trampas.py` vigila
  `ConfirmTalentWipe`.
- **Buffett:** dentro: `T.Resolver`, `T.PlanCompra`, Compartir y la flecha al instructor. Fuera: el reinicio y su precio.
- **Archivos:** `src/Alfa_Builds/Pagina.lua` (:216-231), `src/Alfa_Builds/Compartir.lua`, `src/Alfa_Builds/Avisos.lua`
  (`llevarAlInstructor`), `tools/trampas.py`.
- **Banco:** `prueba_177_otro_camino.lua`: misma rama con 6 fuera → «Seguir desde mi árbol» → `st.fuera = 0`,
  `T.PlanCompra` válido, un solo importado tras dos clics; «Llévame a reiniciar» pone la flecha; simular reinicio → la
  tarjeta dice «Aplicar 28 puntos» sin aviso. Falla con HEAD.
- **Juego:** solo si tiene puntos fuera o cambia de rumbo. Si no, no ve nada (decisión 12).

### 25. Tu arma y tu plan, de acuerdo
- **Para el jugador:** si tu plan es «Furia con dos armas» y llevas una de dos manos (o «Armas» con escudo), la tarjeta
  de Talentos lo marca con el porqué y «Buscar mi arma». Nada si tu objetivo es «Tanque».
- **H:** `b.armas` solo se usa como insignia (`Pagina.lua:337`) y para filtrar la búsqueda (`Equipo.lua:126`);
  `E.LlevasDosManos` existe (`Equipo.lua:115-122`) y nadie compara tus manos con el plan. *Corrección de líneas:* los
  planes de Furia con `armas = "dual"` están en `Warrior.lua:208, 240, 272, 303`; Armas sube Especialización a dos manos
  (:53).
- **I:** el plan sabe el arma pero no mira tus manos.
- **Fórmula:** elegir plan y equipar armas → los talentos de ese tipo no rinden → H → puntos gastados que no dan nada en
  grupo → leer el resumen del plan; límite: solo al elegir → nadie revisa al cambiar de arma.
- **KPI:** desacuerdos arma-plan sin decirse. Base 100 % (nada lo compara). Meta 0 %: la insignia en la tarjeta y, como
  mucho, un aviso al día por combinación con `detalle = true`; nunca en pelea.
- **Korzybski:** la insignia «Dos armas» es el mapa del plan; el territorio es lo que tienes en las manos.
- **Feynman:** un talento de dos manos sin arma de dos manos vale cero.
- **Marks:** quien tanquea un rato con escudo recibiría avisos de más: uno al día y nada con objetivo «Tanque»; respetar
  los conjuntos de cambio (pesca).
- **Munger:** se haría peor avisando en cada cambio o en pelea: `N.Antirrebote` y fuera de combate.
- **Buffett:** dentro: el equipo y el plan, los dos de Alfa. Fuera: qué arma es mejor (eso es la 26 y Puntaje).
- **Archivos:** `src/Alfa_Builds/Builds.lua` (al cambiar ranuras 16/17), `src/Alfa_Builds/Equipo.lua`,
  `src/Alfa_Builds/Pagina.lua`.
- **Banco:** `prueba_177_arma_plan.lua`: dual con 2M, 2M con escudo, coincide, tanque con escudo → marca, marca, nada,
  nada; segunda vez el mismo día → sin aviso. Falla con HEAD.
- **Juego:** ponerse un arma que su plan no usa y ver la marca en Talentos.

### 26. «Ponte esto» conoce el arma de tu plan
- **Para el jugador:** si «Ponte esto» o el globo te ofrecen un arma de una mano con tu plan de dos manos (o al revés),
  la misma línea dice «no es la de tu plan (Dos manos)». No te la esconde: tú decides.
- **H:** `N.Equipo.Usable`/`EsMejora` no conocen el plan (`Puntaje.lua:355-386`; `b.armas` solo en `Equipo.lua:126` y
  `Pagina.lua:337`). El texto de la oferta solo dice la ganancia (`Bolsas/Mejora.lua:193-195`). Esta mejora sale de la
  revisión: Alfa mismo puede causar el desacuerdo que la 25 avisaría.
- **I:** los pesos comparan estadísticas; el tipo de arma del plan es otra cosa que nadie le pasa a la oferta.
- **Fórmula:** botín → oferta → te la pones → tu plan pierde sus talentos de arma → H → «Ponte esto» empuja contra tu
  plan → leer el plan; límite: nadie lo cruza → la oferta no conoce `b.armas`.
- **KPI:** ofertas de arma que el plan no usa, sin decirlo. Base 100 %. Meta 0 %, en la misma línea (sin aviso nuevo ni
  tercera línea del globo: `B.ORDEN_GLOBO`).
- **Korzybski:** «+9 %» es el mapa de las estadísticas; el territorio incluye tus talentos de arma, que ese número no ve.
- **Feynman:** la mejora real es la del arma más la de tus talentos con ella; si el talento se apaga, la cuenta cambia.
- **Marks:** si se castiga el arma en los pesos, nunca te ofrecerá la que de verdad te conviene; por eso decirlo, no
  esconderla ni cambiar la puntuación.
- **Munger:** se haría peor sumando un aviso o una línea nueva al globo; va en la que ya está.
- **Buffett:** dentro: `b.armas` y `E.LlevasDosManos`. Fuera: juzgar si el plan elegido es bueno.
- **Archivos:** `src/Alfa_Bolsas/Mejora.lua`, `src/Alfa_Comodidades/Mejoras.lua` (`Mj.Linea`), `src/Alfa_Builds/Equipo.lua`.
- **Banco:** `prueba_177_oferta_plan.lua`: plan de Armas, maza de una mano mejor en las bolsas → el texto lo dice; con
  plan sin `armas` → igual que hoy. Falla con HEAD.
- **Juego:** con un arma de otro tipo en las bolsas, leer su globo y el aviso.

### 27. Tu habilidad con cada arma
- **Para el jugador:** si «Ponte esto» te ofrece una maza y llevas Mazas en 45 de 185, la misma línea lo dice
  («fallarás más hasta subirla»). Y el aviso de habilidad baja también mira tu segunda arma y tu arco, fusil o arrojadiza.
- **H:** `Ar.LineaMano` lee solo la ranura 16 (`Armas.lua:102-108`), `Ar.Baja` solo esa (:117-121) y el evento sale si la
  ranura no es la 16 (:271); `Ar.SUBCLASE` ya incluye arcos, fusiles, ballestas y arrojadizas (:47-48). `Usable` solo
  devuelve «skill» si no conoces la línea (`Puntaje.lua:377`); el globo ya dice quién enseña un arma que no sabes
  (`Comodidades/Mejoras.lua:161-176`). El aviso ya va con `detalle = true` (:265-266).
- **I:** `Armas.lua` nació pensando en la de dos manos; la oferta solo pregunta «¿la conoces?», no «¿qué tan alta?».
- **Fórmula:** botín → oferta → te la pones → fallas más → H → el +15 % del número se vuelve menos daño, y en grupo un
  jalón fallado → el aviso tranquilo *después*, solo en Completo y solo de la 16 → se mira una ranura y tarde.
- **KPI:** en el banco: ranuras vigiladas 1 de 3 → 3 de 3; ofertas de arma con habilidad < 50 % del tope que lo dicen
  0 % → 100 %. En el juego, la cuenta de la 40 (puestas y quitadas en 10 min) como segunda medida.
- **Korzybski:** el número de la flecha es el objeto; el territorio son los golpes que conectan con tu habilidad de hoy.
- **Feynman:** daño real = daño del arma × probabilidad de pegar; da igual en qué mano esté.
- **Marks:** más avisos: uno por arma al día, `detalle = true`; la munición no es arma y queda fuera.
- **Munger:** se haría peor sumando una tercera línea al globo; va en la de «Conviene más» o en lugar de la del maestro.
- **Buffett:** dentro: `C_SkillInfo` y `AlfaArmas.Mano/Tuyas`, sin cargar datos en el globo.
- **Archivos:** `src/Alfa_Inicio/Armas.lua`, `src/Alfa_Bolsas/Mejora.lua` (:193-195), `src/Alfa_Comodidades/Mejoras.lua`.
- **Banco:** `prueba_177_habilidad_arma.lua`: ranuras 17 y 18 con 20/185 → 1 aviso cada una, con 150/185 → 0; guerrero 37
  con Mazas 40/185 y una maza mejor → la oferta lo dice. Falla con HEAD.
- **Juego:** ponerse un arma a distancia de otro tipo y ver el aviso una vez; mirar el globo de un arma poco usada.

### 28. «Ponte esto» con «Esta no», sin atorarse
- **Para el jugador:** cuando te cae una pieza mejor, el aviso te deja ponértela o decir «Esta no». Si lo dejas pasar,
  la siguiente mejora sí te sale.
- **H:** el aviso trae una sola acción (`Bolsas/Mejora.lua:196-198`); `avisados[o.id] = true` (:192) y el `return` de
  :209 atoran la cola; la primera solo sale con ponerla, `NoEsta` o `Cerrar` (`Comodidades/Mejoras.lua:365-392`), que se
  publican (`Opciones.lua:317-318`) y nadie llama. `wearDeclined` hoy es para siempre (`Mejoras.lua:275-285`).
  *Corrección:* las flechas verdes salen en las bolsas **del juego** (`Mejoras.lua:186-200`), que él sí abre: el daño es
  la cola atorada, no «0 visitas a Bolsas».
- **I:** el aviso que se fue no es una respuesta; el código lo trataba como «ya avisado».
- **Fórmula:** botín → cola de ofertas → aviso de la primera → se va a los 15 s → H → tras una mazmorra con 2-4 piezas,
  solo la primera se ofrece → la flecha verde; límite: hay que verla pieza por pieza → nadie saca a la primera de la
  cola.
- **KPI:** mejoras ofrecidas tras ignorar una, con 3 piezas seguidas. Base 1 de 3; «Esta no»: 0 clics posibles. Meta 3 de
  3 y «Esta no» a 1 clic, respetado tras /reload.
- **Korzybski:** callar no es contestar.
- **Feynman:** una cola solo avanza si alguien saca el primero.
- **Marks:** «Esta no» para siempre podría ocultar algo que a otro nivel convenga: olvidarlo al subir 5 niveles es nuevo
  (decisión 20) y va con su prueba.
- **Munger:** hoy, ignorar la primera calla todas: justo lo que se quita.
- **Buffett:** la cola existe y las dos funciones ya están escritas.
- **Archivos:** `src/Alfa_Bolsas/Mejora.lua`, `src/Alfa_Comodidades/Mejoras.lua`, `src/Alfa_Comodidades/Opciones.lua`.
- **Banco:** `prueba_177_ponte.lua`: 3 piezas mejores, se vence el primer aviso → salen las otras dos (`C.Cerrar` la manda
  al final); «Esta no» en la segunda y no vuelve tras /reload simulado. Falla con HEAD.
- **Juego:** tras una mazmorra con dos piezas mejores, dejar pasar el primer aviso y ver el segundo.

### 29. Placas y malla, solo si ya las aprendiste
- **Para el jugador:** al llegar al 40, Alfa no te ofrece placas hasta que aprendas Placas con tu instructor; mientras,
  te dice «Aprende Placas con tu instructor» con «Llévame».
- **H:** `Usable` deja pasar armadura de un escalón más con `en40` y solo sube `desde` a 40
  (`Puntaje.lua:364-368`; `PUEDE.WARRIOR.en40 = 4`, :137), sin revisar el hechizo (Placas 750, Malla 8737; grep: ningún
  `IsSpellKnown` en `Puntaje.lua`). La única red es `C_PlayerInfo.CanUseItem` (:382-384), que existe en la
  documentación (`PlayerInfoDocumentation.lua:39`). Esta mejora sale de la revisión.
- **I y supuesto:** no está comprobado si `CanUseItem` de Forever dice `false` sin la habilidad de armadura. Si lo dice,
  el error no existe en el juego y solo hay que cubrir el banco; si no, «Ponte esto» y las flechas ofrecen placas que el
  juego no deja poner.
- **Fórmula:** subir al 40 con placas en las bolsas → flecha verde y «Ponérmelo» → el juego se niega → H → la mejora más
  grande del guerrero se vuelve un error al primer clic → ninguna → la regla del 40 supone el entrenamiento.
- **KPI:** ofertas de placas (o malla) sin saber el hechizo. Base: 100 % en el banco al 40; en el juego, lo dice la
  sonda. Meta 0 %.
- **Korzybski:** «se aprende en el 40» no es «lo sabes al 40».
- **Feynman:** puedes ponerte placas si sabes Placas; el nivel solo te deja aprenderla.
- **Marks:** el paladín y el cazador/chamán pasan por lo mismo: la misma regla para los cuatro.
- **Munger:** se haría peor si se apoya solo en `CanUseItem` sin comprobarlo: primero un `/dump` en el juego.
- **Buffett:** dentro: `IsSpellKnown`, como ya hacen `Listo.lua` y `Domar.lua`.
- **Archivos:** `src/Alfa_Builds/Puntaje.lua` (:364-368), sonda en `/alfa confirmar`.
- **Banco:** `prueba_177_placas.lua`: guerrero 40 sin 750 → no es usable y la razón dice «aprende»; con 750 → sí. Falla
  con HEAD.
- **Juego:** al 40, antes de entrenar, una pieza de placas no debe tener flecha verde; después de entrenar, sí.

### 30. Al subir de nivel, lo que ya te puedes poner
- **Para el jugador:** en la tarjeta de nivel que ya sale: «Ya puedes ponerte: 2 piezas» con «Ponérmelas», solo lo que
  el juego te deja equipar ya. Si son placas y aún no sabes Placas: «Aprende Placas con tu instructor y te las pongo».
- **H:** la oferta solo mira lo que llega (`Comodidades/Mejoras.lua:336-340`, `n > antes`); sin `PLAYER_LEVEL_UP` en las
  dos rutas de «Ponte esto» (solo `Puntaje.lua:729`); `Floja.lua` ya busca en tus bolsas hasta 3 niveles arriba
  (cabecera :1-26), solo para la ficha; la tarjeta de nivel es `N.FestejoNivel` (`Alfa_Inicio/Nivel.lua`).
- **I:** «nuevo en tus bolsas» no es «nuevo para ti»: cambió tu nivel, no la bolsa.
- **Fórmula:** guardar una pieza que pide tu siguiente nivel → al subir nadie la ofrece → H → el salto a placas depende de
  ver una flecha → la flecha verde; límite: hay que buscarla → solo se vigila la llegada.
- **KPI:** piezas que se vuelven usables al subir y Alfa ofrece. Base 0. Meta todas, en la tarjeta de nivel; 0 avisos
  nuevos. En el banco: guerrero 39→40 con y sin el hechizo 750.
- **Korzybski:** la bolsa no cambió; cambiaste tú.
- **Feynman:** una pieza se vuelve mejora porque llega o porque tú cambias.
- **Marks:** muchas piezas a la vez: solo las que ganan al menos `gear.minUpgrade`, en una sola línea.
- **Munger:** se haría peor sin la 29 (ofrecería placas sin saber Placas): va después de ella.
- **Buffett:** reutiliza `EsMejora` o el barrido de `Floja` una vez, fuera de combate; nunca se pone sola.
- **Archivos:** `src/Alfa_Comodidades/Mejoras.lua`, `src/Alfa_Inicio/Nivel.lua`, `src/Alfa_Builds/Floja.lua`.
- **Banco:** `prueba_177_al_subir.lua`: 39→40 con 2 piezas de placas: sin 750 → la línea de aprender; con 750 → «Ya puedes
  ponerte: 2». Falla con HEAD.
- **Juego:** guardar una pieza que pida el siguiente nivel; al subir, la tarjeta debe nombrarla.

### 31. Una sola decisión de con qué rama se compara
- **Para el jugador:** «Equipo y estadísticas» dice con qué rama compara Alfa tu equipo y de dónde sale. Activar tu plan
  manda sobre un ajuste viejo; si un ajuste viejo manda, lo dice y ofrece «Usar mi plan».
- **H:** `E.Rama` da prioridad a `gear.spec.<CLASE>` (`Puntaje.lua:442-445`) y `E.Pesos` hace que gane sobre el plan
  activo (:466-469); `Pesos.lua:59-66` solo lo vuelve a «auto» si valía «custom:»; la página dice «Activo» mirando solo
  `M.Pesos.Activa()` (`Pagina.lua:942-947`) aunque `E.Rama` ya devuelve la fuente. En su juego `gear.spec` se cambió 1 vez;
  su valor no se conoce.
- **I:** dos lugares deciden la rama y solo uno se ve.
- **Fórmula:** comparar equipo → un ajuste invisible gana al plan → H → todas las flechas juzgan con otra rama y la página
  dice «Activo» → «Volver a automático»; límite: no toca el ajuste → la fuente de `E.Rama` no se muestra.
- **KPI:** decisiones de rama invisibles: 1 → 0. Base real: `leer_juego` amplía `gear.spec.*` (sin nombres); si vale
  «auto», a él no le pasa.
- **Korzybski:** «Activo» en la página no era el estado real de Puntaje.
- **Feynman:** una pregunta (¿con qué rama comparo?), una respuesta en un lugar.
- **Marks:** *corregido:* **sin migración**: `P.Activar` deja `gear.spec.<clase>` en «auto» al activar tu plan; quien
  nunca activó un plan conserva su ajuste.
- **Munger:** la peor mentira es la que no da error: un ajuste invisible que gana.
- **Buffett:** dentro: una línea en una tarjeta que ya existe y un cambio en `P.Activar`.
- **Archivos:** `src/Alfa_Builds/Pesos.lua` (:59-66), `src/Alfa_Builds/Pagina.lua` (:942-960), `tools/leer_juego.py`.
- **Banco:** `prueba_177_rama.lua`: `gear.spec.WARRIOR = "fury"` y plan de Armas activo → hoy `E.Pesos` usa fury y la
  tarjeta dice «Activo» (falla con HEAD); tras activar, usa arms y la tarjeta dice la fuente.
- **Juego:** abrir Equipo y estadísticas y leer con qué compara.

### 32. La velocidad del arma cuenta para golpes del arma
- **Para el jugador:** entre dos armas de dos manos con el mismo daño por segundo, Alfa prefiere la lenta si tu plan pega
  con Golpe mortal, Abrumar o Torbellino, y dice por qué.
- **H:** `puntuar` suma `dps × peso` sin velocidad (`Puntaje.lua:495-506`); `FUERZA_2M` dps = 7 y arms usa esos pesos
  (`PesosAlfa.lua:42`); `AD.Objeto` ya trae la velocidad (campo 22, `DatosPropios.lua`). Lo puesto y lo de las bolsas se
  puntúa con `statsDelJuego(enlace)` (`Equipo.lua:274`), que solo da el DPS.
- **I y supuesto:** en el clásico el golpe instantáneo usa el daño del arma + poder de ataque / 14 × velocidad (sin
  normalizar). Que Forever no normalice es un supuesto: se mide antes.
- **Fórmula:** elegir entre armas → dos de igual DPS salen iguales → H → menos daño en cada golpe especial de 37 a 45 →
  el DPS pesa 7; límite: no distingue velocidad → la velocidad no entra en la cuenta.
- **KPI:** diferencia entre 2,0 s y 3,6 s de igual DPS, rama arms. Base 0 %. Meta: con poder de ataque 600, la lenta gana
  por el % calculado a mano y escrito en la prueba; fury con dos armas no cambia de orden en la mano izquierda.
- **Korzybski:** el DPS es un promedio que no describe el golpe que usas; y la fórmula del clásico es mapa hasta medirla
  en Forever.
- **Feynman:** la velocidad multiplica tu poder de ataque en cada golpe instantáneo.
- **Marks:** *corregido:* solo dos manos y mano derecha (nunca `comoSegunda`), solo arms, fury, retribution y
  enhancement; si a una de las dos le falta la velocidad, se compara como hoy. Va después de la 31.
- **Munger:** se haría peor comparando un arma con velocidad contra una sin ella (las propias de Forever).
- **Buffett:** datos propios (VMaNGOS con crédito) y pesos de Alfa; nada de webs.
- **Archivos:** `src/Alfa_Builds/Puntaje.lua`, `src/Alfa_Builds/PesosAlfa.lua`, nota de la razón del peso; sonda
  callada en `/alfa confirmar` (Golpe mortal con dos armas de igual DPS en `C_DamageMeter`).
- **Banco:** `prueba_177_velocidad.lua`: empate hoy (falla con HEAD); con el término, la lenta gana por el % escrito; fury
  dual sin cambios en la izquierda.
- **Juego:** primero la sonda; luego pasar el ratón por dos armas parecidas.

### 33. Una sola lista de mejoras, la honesta
- **Para el jugador:** en «Equipo», ranura por ranura, la siguiente pieza que sí puedes conseguir y dónde: la misma que
  dice tu ficha. Se busca sola al abrir esa vista, solo si tu equipo cambió.
- **H:** `E.Buscar` tiene `op.vale` (`Equipo.lua:13-14`, :269, :317) y la página lo llama sin él (`Pagina.lua:894-897`);
  `Floja` sí filtra (tu bando, misión que puedes tomar, ≥ 5 %, comerciante de tu lado; `Floja.lua:5-16`, :352) y solo sale
  en la ficha, una ranura (`Ficha.lua:526-530`). Además usan pesos distintos: la página `M.Pesos.Pesos(b)`, Floja los de
  `N.Equipo`. En su juego, «Equipo y estadísticas» 0 toques.
- **I:** dos respuestas a «¿qué me pongo después?» que pueden no coincidir.
- **Fórmula:** buscar la siguiente pieza → la lista puede traer cosas del otro bando o al 1 % y pide un clic → H → nadie
  confía en ella → dos vistas; límite: no usa ninguna → filtro y pesos distintos.
- **KPI:** búsquedas que contestan «qué sigue»: 2 → 1, con la misma `vale` y los mismos pesos (`E.Pesos()`). En el banco:
  la pieza de la ficha es la primera de su ranura en la página; un objeto del otro bando o al 1 % no sale.
- **Korzybski:** «lo mejor» de una base de datos no es lo mejor que puedes ir a buscar.
- **Feynman:** una mejora vale lo que ganas entre lo que tardas en conseguirla.
- **Marks:** *corregido:* buscar sola solo al abrir la subpágina «Equipo» (`P.Ir("equipo")`), no al abrir Talentos, y
  solo si cambió la firma del equipo (la caché de Floja); con el filtro estricto, un vacío honesto («nada a tu alcance
  cerca de tu nivel»).
- **Munger:** una lista que dice algo que no puedes conseguir enseña a no mirarla.
- **Buffett:** junta código que ya existe; no suma página. Lo visual se enseña antes.
- **Archivos:** `src/Alfa_Builds/Equipo.lua`, `src/Alfa_Builds/Floja.lua`, `src/Alfa_Builds/Pagina.lua`.
- **Banco:** `prueba_177_una_lista.lua`: objeto del otro bando en los datos → hoy sale (falla con HEAD); ficha y página
  coinciden.
- **Juego:** abrir Talentos > Equipo: la lista sin buscar y la misma pieza que la ficha.

### 34. «Prepárame» pasa por tu instructor
- **Para el jugador:** si pides que Alfa te prepare para una mazmorra y tienes rangos sin entrenar, la primera parada es
  tu instructor, con lo que cuesta.
- **H:** `P.Preparar` (`Mazmorras/Plan.lua:563-590`) solo arma misiones o la entrada; ningún archivo de `Alfa_Mazmorras`
  menciona instructor, entrenador, `PorAprender` ni `PorEntrenar`. `N.PorAprender` da cuenta y costo
  (`Nivel.lua:266-280`); `Ciudad.lua` tiene `Cd.PorEntrenar` (:35) y la parada «class» (:44, :63-64).
- **I:** el plan de la mazmorra y la vuelta a la ciudad no se hablan.
- **Fórmula:** prepararse para una mazmorra → entras con rangos viejos con el instructor en la misma ciudad → H → menos
  daño y amenaza con desconocidos → el resumen de nivel; límite: si subiste en el campo, nada lo junta → dos planes
  separados.
- **KPI:** planes «Prepárame» con rangos sin entrenar que no pasan por él. Base 100 %. Meta 0 %: una parada «Entrenar (N ·
  costo)» solo si `conocido` es verdadero, alcanza el oro, está en el mismo continente y suma menos de 3 minutos; también
  en la rama «Te llevo a la entrada». Sin avisos nuevos: la línea va en `P.Frase`.
- **Korzybski:** «preparado» significaba «con tus misiones», no «con tu personaje al día».
- **Feynman:** antes de una pelea difícil, primero se afila el arma.
- **Marks:** alarga el viaje: solo con las condiciones de arriba.
- **Munger:** sin `conocido` no hay cuenta fiable: no se agrega la parada.
- **Buffett:** dentro: los planes de Alfa y `PorAprender`.
- **Archivos:** `src/Alfa_Mazmorras/Plan.lua`, `src/Alfa_Rutas/Ciudad.lua`.
- **Banco:** `prueba_177_preparame_instructor.lua`: `PorAprender = 3` → el plan empieza en el instructor (también sin
  misiones); `= 0` o sin conocer → igual que hoy. Falla con HEAD.
- **Juego:** subir en el campo, tocar «Prepárame» y ver la parada.

### 35. La mazmorra recomendada pesa lo que cae para ti
- **Para el jugador:** «Para tu nivel ahora» elige, entre las de tu nivel, la que más mejoras te da, y lo dice
  («Monasterio: 4 mejoras para ti»), si Alfa ya lo sabe.
- **H:** el puntaje (`Vista.lua:158-168`) y el ajuste de las 3 mejores (:181-196) no cuentan equipo; `Pm.Lista`
  (`ParaMi.lua:37-66`) sí, pero pide `D.BotinDe` y `D.Mejora` por objeto y el paquete `Alfa_Datos_Botin`; cargar datos al
  pintar Hoy está prohibido (`Vista.lua:210-221`).
- **I:** dos funciones propias que no se hablan.
- **Fórmula:** elegir mazmorra → la recomendada ignora el equipo → H → en 35-40 hay varias a la vez → el aviso al entrar;
  límite: ya elegiste → el equipo no entra a la cuenta.
- **KPI:** equipo en la cuenta de la recomendada. Base: no cuenta. Meta: cuenta, con `min(mejoras, 6) × 6` (el mismo peso
  que las misiones, sin umbral inventado), solo si hay cuenta guardada; `V.Recomendada` nunca carga `Alfa_Datos_Botin`.
- **Korzybski:** «para tu nivel» no es «para ti».
- **Feynman:** valor de una vuelta = experiencia + misiones + equipo; falta el tercero.
- **Marks:** *corregido:* la cuenta se guarda por mazmorra y firma del equipo, la calcula `Pm` cuando el paquete ya está,
  fuera de combate y con `N.Tarea`; sin cuenta, se recomienda como hoy.
- **Munger:** mandarlo donde nada le sirve es ignorar su equipo; romper la regla de Hoy sería peor.
- **Buffett:** dentro: dos funciones propias.
- **Archivos:** `src/Alfa_Mazmorras/Vista.lua`, `src/Alfa_Mazmorras/ParaMi.lua`.
- **Banco:** `prueba_177_recomendada.lua`: dos del mismo nivel, una con 3 mejoras guardadas → hoy gana la otra (falla con
  HEAD); y `V.Recomendada` no carga el paquete.
- **Juego:** mirar «Para tu nivel ahora» y compararlo con `/alfa mazmorras parami`.

### 36. En la tirada, «para ti» sin pasar el ratón
- **Para el jugador:** cuando sale una tirada, junto a ella una línea corta: «Para ti: +12 % · Cabeza», en el mismo cuadro
  donde Alfa ya dice qué le falta a tu grupo. Si no es mejora, no dice nada. Alfa nunca tira por ti.
- **H:** `alTirar` (`GrupoBotin.lua:102-112`) solo pinta lo que necesita el grupo; se escucha solo con `propio()`,
  `g.Activo()`, `party.show` y `party.lootNeeds` (:125-128); el marco cuelga de `GroupLootContainer` (:62-66);
  `Mj.Linea` da «+12 % · Cabeza» y devuelve `nil` si no hay comparación (`Mejoras.lua:60-65`).
- **I y supuesto:** con desconocidos sin Alfa, `g.Activo()` puede no cumplirse y la línea nunca saldría en el caso que la
  motiva. No se sabe el valor de `party.show` ni `lootNeeds` en su juego.
- **Fórmula:** tirada con tiempo → hay que pasar el ratón por cada objeto → H → pedir mal en grupos de desconocidos → el
  globo; límite: un gesto por objeto con prisa → el dato vive en otro lugar.
- **KPI:** gestos para saber si es mejora: 1 por objeto → 0.
- **Korzybski:** el marco de la tirada muestra el objeto; lo que vale para ti vive en otro lado.
- **Feynman:** la decisión necesita el dato en el momento de decidir.
- **Marks:** *corregido:* la línea no depende de `party.lootNeeds` ni de `AlfaGrupo.Activo()`: oye `START_LOOT_ROLL` con
  el ajuste de mejoras que ya existe; nada de «No la puedes usar» inventado.
- **Munger:** pedir mal es dar el dato tarde; tirar por él rompería la regla 3.
- **Buffett:** el cuadro y la línea ya existen. Antes, una sonda callada: ¿existe `GroupLootContainer` y sale la tirada?
- **Archivos:** `src/Alfa_Manada/GrupoBotin.lua`, `src/Alfa_Comodidades/Mejoras.lua`.
- **Banco:** `prueba_177_tirada.lua`: `START_LOOT_ROLL` de una pieza mejor sin grupo de Alfa → hoy nada (falla con HEAD);
  después, la línea y se va al terminar.
- **Juego:** en una mazmorra con tirada de equipo, ver la línea.

### 37. Piedra de afilar o contrapeso antes del jefe
- **Para el jugador:** si llevas una piedra de afilar (filos) o un contrapeso (mazas) y tu arma no lleva nada, la lista
  «Lleva a esta mazmorra» lo dice antes del jefe. Si no llevas, no dice nada.
- **H:** `Co.Recomendados` (`Consumibles.lua:251-270`) solo da venenos al pícaro (:263); no hay piedras ni contrapesos.
  `Inicio/Clase.lua` ya lee el arma con `GetWeaponEnchantInfo` («Sin encantar», :483-490), solo para el chamán de mejora
  (:607-612).
- **I:** «listo para el jefe» tenía un hueco del tamaño de una clase.
- **Fórmula:** entrar a una mazmorra → la piedra comprada se queda en la bolsa → H → daño gratis que no se usa → nada para
  el guerrero → la lista solo piensa en pícaros.
- **KPI:** entradas con piedra en las bolsas y arma sin nada, sin decirlo: 100 % → 0 %, en la línea que ya existe; 0
  avisos nuevos.
- **Korzybski:** el mapa de «listo» no incluía el arma.
- **Feynman:** si la traes y no la usas, vale cero.
- **Marks:** *corregido:* sin «cuál sirve a tu nivel» cuando no la llevas, para no empujar compras.
- **Munger:** dos lecturas del arma serían dos verdades: se usa la de `Clase.lua`.
- **Buffett:** ids de VMaNGOS con crédito, filtrados por la subclase del arma puesta (`GetItemInfoInstant`); los de
  Forever se comprueban.
- **Archivos:** `src/Alfa_Mazmorras/Consumibles.lua`, `src/Alfa_Inicio/Clase.lua` (una función para leer el arma),
  `tools/datos.py`.
- **Banco:** `prueba_177_piedra.lua`: guerrero con piedra y arma sin nada → hoy nada (falla con HEAD); con el arma ya
  afilada → nada.
- **Juego:** entrar con una piedra sin usar y leer la línea antes del jefe.

### 38. Lo que tus oficios te pueden hacer
- **Para el jugador:** en «Equipo», una línea si uno de tus oficios crea algo que es mejora para ti: «Con tu Herrería
  puedes hacerte: <pieza> (+8 %)». Si tus oficios no crean nada para tu clase, no dice nada.
- **H:** «¿Qué oficio elijo?» ya sabe si una pareja crea lo que usa tu clase (`El.ParaTi`, `Comercio/Elegir.lua:111-117`)
  y cuenta piezas de sus recetas (`El.Parejas("guardadas")`, :174-177), pero vive en «Mis oficios»; la vista «Equipo»
  (`Pagina.lua:723-990`) no menciona oficios. Esta mejora sale de la revisión (la profesión que ayuda al build).
- **I y supuesto:** no sé qué oficios tiene su guerrero (se lee con `leer_juego`). Lo que Alfa sabe de recetas
  (`AD.Receta`) alcanza para comparar la pieza creada con `N.Equipo.Comparar`.
- **Fórmula:** subir un oficio de crear → nadie dice que puedes hacerte una pieza mejor → H → se compra o se espera botín
  que podías hacer → «Mis oficios»; límite: habla de oro, no de tu equipo → los datos del oficio no llegan a Equipo.
- **KPI:** mejoras que puedes crear con tus oficios y que Equipo no menciona. Base: todas (no se menciona ninguna). Meta:
  la mejor, en una línea; solo con piezas ya contadas («guardadas»), nunca contando al abrir.
- **Korzybski:** «Mis oficios» mide oro; tu equipo es otro mapa del mismo territorio.
- **Feynman:** una pieza que puedes hacer hoy es una mejora que no depende de la suerte.
- **Marks:** si cuenta recetas al pintar, la página se traba: solo lo guardado; y solo recetas que ya sabes o puedes
  aprender a tu habilidad.
- **Munger:** se haría peor sugiriendo cambiar de oficio (eso es «¿Qué oficio elijo?», no Equipo).
- **Buffett:** dentro: `Elegir`, `AD.Receta` y `N.Equipo`. Fuera: precios de materiales (eso es oro).
- **Archivos:** `src/Alfa_Builds/Pagina.lua` (una línea en «Equipo»), `src/Alfa_Comercio/Elegir.lua`,
  `src/Alfa_Builds/Equipo.lua`.
- **Banco:** `prueba_177_oficio_equipo.lua`: guerrero con Herrería y una receta conocida que es mejora → la línea; sin
  oficio de crear → nada. Falla con HEAD. Lo visual se enseña antes.
- **Juego:** si tiene un oficio de crear, abrir Equipo y leer la línea (decisión 17).

### 39. Quitar el «Abrir» repetido y un nombre para la ventana
- **Para el jugador:** en Talentos cada tarjeta se abre con un clic en ella; se van los botones «Abrir» que hacían lo
  mismo, y la ventana del juego se llama igual en todos lados.
- **H:** `Pagina.lua:694-702`: Equipo, Compartir y Ayudas de combate tienen `alClic` y una secundaria «Abrir» con la
  misma función; «Abrir la ventana de talentos» en :200, :230, :250 y «Abrir la ventana del juego» en :649, todos con
  `seguroTalentos`. En su juego, «Abrir» y los dos nombres están entre lo no tocado (N.Uso junta los tres «Abrir»: la
  base de 4 es por código).
- **I:** el «Abrir» venía de cuando la tarjeta no era clicable.
- **Fórmula:** usar Talentos → botones que repiten → H → más que leer en una página que abre poco → ninguna → restos.
- **KPI:** botones que repiten otra acción: 4 → 0; `prueba_botones` sin mudos nuevos.
- **Korzybski:** dos nombres sugieren dos lugares; es una sola ventana.
- **Feynman:** si tocar la tarjeta la abre, el botón lo dice dos veces.
- **Marks:** quien usaba «Abrir» por costumbre: la tarjeta entera responde y el cursor de mano lo muestra.
- **Munger:** se haría peor quitando el `seguro = seguroTalentos`: se queda.
- **Buffett:** dentro: `Pagina.lua` y los textos.
- **Archivos:** `src/Alfa_Builds/Pagina.lua`, `tools/renombrar_texto.py` (queda «Abrir la ventana de talentos»),
  `textos/<loc>/*.json` + `tools/textos.py generar`, `tools/botones.json`.
- **Banco:** `prueba_botones` y `prueba_letras` con `BANCO_PAGINAS=builds`; IDIOMAS AL DÍA.
- **Juego:** abrir Talentos y ver «Más para tu personaje» sin los «Abrir».

### 40. Medir el buildeo en tu juego
- **Para el jugador:** nada que ver. Alfa cuenta en tu PC, sin nombres, qué plan elegiste, cuántos puntos dejaste libres
  y cuántas mejoras te ofreció y te pusiste, para saber qué sirve.
- **H:** `leer_juego.py --detalle` no tiene sección de talentos ni de equipo (solo Talentos 5 y Aplicar 1); `Builds.lua`
  guarda `d.eleccion` (:52-59); `Us.Clic` sale si el botón no es de una página (`Uso.lua:159-165`) y existe
  `N.Uso.Anotar(p, clave)` (:20-35). «equipo» ya es una subpágina de Talentos (`Pagina.lua:695`).
- **I:** las dos mediciones de la propuesta (39 y 40) eran una sola necesidad; juntas dejan sitio a una mejora que sí se
  siente (la 38).
- **Fórmula:** decidir qué mejorar del buildeo → el informe no dice nada de talentos ni equipo → H → las 21-38 se
  juzgarían por opinión → preguntarle; límite: la memoria no es medida → nadie lo anota.
- **KPI:** cifras en el informe. Base 0. Meta: de talentos 4 (objetivo/estilo/rama, libres al salir con su nivel, fuera
  del plan, rangos con Aplicar contra a mano); de equipo 5 (ofrecida, puesta, «Esta no», ignorada, tirada que era
  mejora), solo de las mejoras que se aprueben. Sin «puntos libres más de 10 min» (guardar libres al salir basta).
  Además, `leer_juego` muestra en solo lectura `gear.spec.*`, `party.show` y `party.lootNeeds`.
- **Korzybski:** «abrió Talentos 5 veces» es el mapa del uso; el territorio es si sus puntos están puestos.
- **Feynman:** para saber si una ayuda sirve: veces ofrecida y veces aceptada.
- **Marks:** más peso en lo guardado: un registro por personaje con tope (`U.Podar`, 30 entradas) y una clave propia que
  no es página (`equipo.avisos`, en `Us.EXPLICITAS`), para no mezclarla con los clics de la subpágina.
- **Munger:** se haría peor mandándolo por la red o guardando nombres: solo local.
- **Buffett:** dentro: `N.Datos`, `N.Uso`, `leer_juego.py`.
- **Archivos:** `src/Alfa_Builds/Builds.lua`, `src/Alfa_Nucleo/Uso.lua`, `src/Alfa_Bolsas/Mejora.lua`,
  `src/Alfa_Comodidades/Mejoras.lua`, `src/Alfa_Manada/GrupoBotin.lua`, `tools/leer_juego.py`.
- **Banco:** `prueba_177_medir_buildeo.lua`: el registro se llena y se poda; los 5 contadores suben en la escena de la 28.
  Falla con HEAD. `N.PorProbar{callado = true}`.
- **Juego:** jugar una semana y leer la sección nueva.

### Decisiones de buildeo para Toxic
12. **Tus puntos por otro camino (24): ¿qué salida va primero?** Recomiendo «Seguir desde mi árbol» (gratis) y luego
    «Llévame a reiniciar»; la otra opción es solo la de reiniciar.
13. **La línea de lo que viene (22): ¿suma el oro de la montura del 40?** Recomiendo que sí, un solo total en una línea;
    si no, solo instructor y talento.
14. **Con qué rama se compara (31): ¿activar tu plan deja el ajuste viejo de rama en automático?** Recomiendo que sí, sin
    migración; la otra es dejarlo y solo mostrar la fuente.
15. **La lista de equipo (33): ¿se busca sola al abrir «Equipo»?** Recomiendo que sí, solo si tu equipo cambió, viendo la
    maqueta antes; la otra es dejar el botón de buscar con el filtro honesto.
16. **La tirada (36): ¿la línea «para ti» aunque no haya otro Alfa en el grupo?** Recomiendo que sí, con el ajuste de
    mejoras que ya existe; la otra es dejarla atada al panel del grupo (casi nunca saldría).
17. **Tus oficios en Equipo (38): ¿la línea?** Recomiendo que sí, solo si tienes un oficio que crea para ti; si no te
    interesa, se queda en «Mis oficios».
18. **¿Tu guerrero ya tiene Actitud rabiosa?** Si sí, la 23 no la verás nunca (se queda para quien le falte); si no, es de
    las primeras.
19. **Orden de trabajo:** recomiendo 40 (medir) y 29 (el error de las placas) primero, luego 31 → 32 y 29 → 30, y el resto
    por esfuerzo.
20. **«Esta no» (28): ¿para siempre o hasta subir 5 niveles?** Recomiendo 5 niveles (a otro nivel puede convenir); la
    otra es dejarlo para siempre, como hoy.

### Para después (buildeo)
| Qué | Por qué |
|---|---|
| Solo lo que tu mascota puede usar (Domar por familia y puntos) | Juega guerrero: nadie la probaría; pide leer `CreatureFamily` |
| Tu árbol real revisa los planes (`leer_juego --arboles` + `talentos.py --vivo`) | Herramienta que no se siente; la medición va en la 40 |
| Los conjuntos de mazmorra cuentan su bono | L, sin saber qué conjuntos tiene Forever ni si `ItemSet` se lee limpio |
| La subasta como fuente de tu siguiente pieza | Más de oro que de build; mejor tras la lista única (33) |
| Tu otro papel: «para tanquear» también cuenta | No se sabe si tanquea; un segundo número en el globo; primero medir (40) |
| Lo que pierdes al cambiar: el encantamiento puesto | Supuesto sin comprobar (`GetItemStats`); a nivel 37 casi nada va encantado |
| Números del plan sobre la ventana de talentos del juego | Puede contaminar `PlayerSpellsFrame`; «Tu árbol» ya lo da |
| La rama y los talentos de un compañero al inspeccionarlo | Necesita sonda de `C_Traits` de inspección; sin confirmar |
| El porqué de cada talento para las otras 8 clases | Mucho texto y traducción para algo que hoy no siente |
| Vigilar la habilidad de Defensa | Sube sola al recibir golpes; casi siempre va al tope |
| Una sola voz para «hechizos por aprender» al subir | Ya existe (`Avisos.lua:233-239`) |
| Aprender todo en el instructor con un clic | Ya existe (`Alfa_Rutas/Entrenador.lua`) |
| Quién enseña un arma que no sabes | Ya existe (globo y `Armas.lua`) |
| Felicidad y comida de la mascota | Ya existe (`Lya/Mascota.lua`, `Inicio/Clase.lua`) |
| Quitar «Compartir con la manada» | Única forma de plan en clases sin planes propios; pesa poco |
| Proponer el objetivo «Mazmorras» porque juega en grupo | Sin dato de su plan; primero la 40 |
| Panel de estadísticas a la vista | Ya existe y es opcional (`Combate/Panel.lua`) |
| Recordar reparar, comida y munición | Ya existe (`Listo.lua`, `Comida.lua`) |
| Elegir la recompensa de misión | Ya existe (`gear.pickTooltip`, `gear.rewards`) |
| Vender el equipo que ya no sirve | Ya existe (`Sugerencias.lua`, `Sobra.lua`, candado) |
| Cambiar de equipo con un clic | Ya existe (`Conjuntos.lua`, `Cambio.lua`) |
| Recomendar encantamientos con su valor | Los datos no traen el efecto; L sin base de juego |
| Listas de «mejor equipo» por clase | Saldrían de webs u otros addons: prohibido |
| Tirar Necesidad o Codicia por él | Regla 3; la 36 solo da el dato |
| Decir en la tirada a quién más le sirve | Solo se sabe clase y armadura: diría cosas falsas |
| Pesos editables a mano | Ya hay pesos por plan; una pantalla de números va contra «menos es más» |
| Nivel de objeto medio en la ficha | Dice poco en el clásico; los pesos ya lo hacen mejor |
| Quitar el respaldo de «Ponte esto» en `Bolsas/Mejora.lua` | Solo corre con Comodidades apagado; medir antes (40) |
| Comparar el equipo de quien inspeccionas con el tuyo | Ya existe (`Inspeccion.lua`, `In.LeSirve`) |

## Lo que solo puede decidir Toxic
1. **Con el recuadro cerrado, ¿los botones del paso se van del todo?** Recomiendo que sí (es lo que pediste); quien los
   quiera fuera apaga «Dentro del recuadro de tu guía». Pregunta nueva de la revisión: **si no tienes tecla puesta para
   el objeto**, ¿guardados (no lo puedes usar sin abrir el recuadro) o sueltos? Recomiendo guardados y que la sonda T3 lo
   diga primero; si no tienes tecla, te propongo ponerle una.
2. **«Grupo»: ¿se queda (opción 1) o viene y va (opción 2)?** Recomiendo que se quede: después del siguiente inicio es
   100 % del juego y conserva lo dicho. La 2 es la literal, con más riesgo.
3. **La primera vez, ¿Alfa pregunta o la crea sola?** Recomiendo preguntar una vez, en un momento tranquilo.
4. **Tonos de los cuadritos: ¿A (el segundo sigue pareciendo de su clase) o B (lo más distinto)?** Recomiendo A, ya
   rehecha con las reglas corregidas; lo decides viendo las maquetas.
5. **En mazmorras, con el recuadro cerrado con la ×, ¿quieres ver la lista del juego?** Recomiendo que sí: dentro de una
   mazmorra es justo donde importa, y no te cambia nada afuera.
6. **«Clan» y «Hermandad»: ¿las dejaste porque el camino era largo o porque no te sirven?** Si es lo primero, la
   plantilla «A tu manera» las reemplaza; si es lo segundo, «Déjalo como estaba» les devuelve su nombre.
7. **Botones a media luz al atenuar o al cerrar en pelea.** Recomiendo que sí (nunca menos de la mitad), viendo la foto
   antes.
8. **Con «En combate: Ocultar», ¿los botones se quedan en la pelea?** Recomiendo que sí: en la pelea es donde los usas y
   el juego no deja traerlos de vuelta hasta que termina. A ti no te cambia nada.
9. **Si tu chat es «im», ¿lo que escribes en «Grupo» va al grupo sin /p?** Recomiendo esperar: primero la compuerta T5;
   mientras tanto, /p.
10. **Tu cuadrito siempre con el primer tono del guerrero.** Recomiendo que sí.
11. **¿Cambia para todos de fábrica, sin ajuste nuevo?** Recomiendo que sí: sigue siendo «Por clase».

## Para después
| Qué | Por qué |
|---|---|
| Leer el registro una vez por ráfaga de eventos | No se siente; entra si la medida de la 16 sale mal |
| Quién lleva cada misión al pasar el ratón por el recuadro | El registro del juego ya lo dice; él apagó `rutas.mapaGrupo`; el recuadro es lo más escaso |
| Pintar solo lo que cambió en el recuadro | 0,15–0,64 ms por pintada en el banco; esperar la medida de la 16 |
| `QUEST_TIMER` repinta solo el reloj | Solo misiones con tiempo, 0,17 ms |
| Quitar las 2 pintadas al pasar el ratón | Son a propósito y cuestan < 0,2 ms |
| «Dos pintadas por cambio de paso» | El banco lo desmiente: una |
| «Tu ruta» en grupo, primero lo común | L, riesgo alto, casi nunca hay otro Alfa; la 5 da antes el dato |
| Abrir el recuadro plegado al elegir una misión tras cerrarlo | Falta la cuenta de la 16 |
| Que el seguimiento del juego vuelva al cerrar el de Alfa fuera de mazmorras | Contradice lo que hizo al cerrarlo |
| Quitar «Misiones cerca» o «Misiones de tu grupo» | Solo 3 de 7 días medidos; la segunda nunca le pudo salir |
| Tiempos del plan a tu ritmo | Ya existe (`H.Factor`, ×2,04) |
| Frenar líneas en cada muerte | Ya existe (metas juntadas cada 3 s) |
| Un aviso «Sigue la cadena» en cada entrega | Se quitó en la 1.5.6 por ruidoso; la 2 lo hace sin aviso |
| Juntar los ~60 oyentes de `QUEST_*` | L y arriesgado; primero medir |
| Llamar «Para después» a apartar el objeto | El nombre ya lo usan `ParaDespues.lua` y «Cerrar mis misiones» |
| Tocar el aullido de Lya (`lya.aullidoMision`) | Él lo prendió; no es ruido repetido |
| Que `party.chatEcho` decida también yendo solo | No lo siente; va con la 10 cuando haga falta |
| «¡Misión completada!» repetiría al juego | No comprobado: primero verlo en su chat |
| «¿Quién puede ayudarte?» (amigos y hermandad) | Sin hermandad ni datos; sería una lista nueva |
| «Tu gente» en Mi manada | Regla de 7 días; saldría casi vacía |
| Una sola voz al entrar (hermandad y vigilados) | A él no le pasa |
| Funciones nuevas de la red | Censo 0; como mucho 2 Alfas en su facción |
| «Busco grupo» directo a un canal o con «/1» | Lo público lo manda él con Intro (regla 3) |
| Saber si un desconocido fuera de tu grupo lleva tu misión | El juego solo sabe de tu grupo |
| «Para (compañero): le faltan 2» con el dato del juego | `IsUnitOnQuest` no dice cuántos faltan: diría cosas falsas |
| Saludo o despedida automáticos | Reglas 3 y 7; la 15 lo deja a un clic |
| Volver a prender el panel del grupo | Él lo apagó y pide otro Alfa |
| «¿Todos listos?» y marcas | Ya existen |
| Lya saluda a la Lya del grupo solo si hay otra | Los susurros ocultos no se ven ni se notan |
| Ventana de chat propia | Invasiva; el chat del juego basta |
| Plantilla «Alfa» (las líneas de Alfa en su pestaña) | Necesita la salida única (10) ya probada |
| «Grupo» tenue cuando estás solo | Solo si al usarla lo extrañas |
| Número de grupo arriba de cada columna en banda de 40 | No juega banda; no hay dos iguales en una columna |
| Seña extra en modo daltonismo | Si R7 no alcanza, se le dice claro primero |
| «Ahora no» como clic derecho del botón | Cambia la costumbre de las bolsas; va en el menú (3) |

## Cómo se trabaja
1. **Frente T primero, en paralelo con B.** Toxic juega la 1.7.6 (T1) y contesta T2 con un `/dump`; mientras, el banco
   aprende a ver los tres pedidos.
2. **Banco antes que código.** Orden: B-1 → B-2 → B-3/B-4 → B-5 → B-6/B-7 → B-8/B-9, con `tools/prueba.py` completo entre
   cada uno. Cada error se reproduce primero: `python -I tools/falla_antes.py <prueba>` debe decir «sí falla con HEAD».
3. **Luego el arreglo, por frentes y con orden en los archivos compartidos:**
   - `Rastreador.lua`: R → 1 → 3 → 9 → 13 → 19 → 16.
   - `PartyChat.lua`: 10 → 8 (la 6 solo agrega un `N.Visto`).
   - `Cliente.lua`: 5 antes que 8, 12 y 15 (o 12 reusa `porElJuego`).
   - P y 11 juntos; 10 deja lista la salida que P usa.
4. **Herramientas que saltan:** `tools/fabrica.py` (y `fabrica_quitadas.json` con razón), `tools/claves.py`,
   `tools/ajustes_vivos.py`, `tools/indice_ajustes.py` (al tocar ajustes de una página propia), `tools/renombrar_texto.py`
   y `.venv/Scripts/python -I tools/textos.py generar` (10 idiomas, IDIOMAS AL DÍA), `tools/notas_version.py --revisar`
   (Novedades de la 1.7.7), `tools/mapa.py` (`docs/MAPA.md`), `tools/regresion.py --aceptar` (solo con el sí de Toxic a
   cada foto), `prueba_140_dia` (sin marcos nuevos que crezcan), `RATON_LIMPIO` y `/alfa raton`, `tools/trampas.py`,
   `tools/restringidas.py`, `tools/revisar.py`.
5. **Migración 15** solo si la limpieza de datos muertos no deja sumar la clave `gruposJuego` (mejora 20). R y G no
   llevan migración (le pegaría al propio Toxic); la 1 tampoco.
6. **Lo visual se enseña antes en una sola hoja:** botones a media luz (R3), la línea del menú de la pestaña y el aviso de
   /p (P2), las maquetas de tonos con la vista de daltónico (G6) y «Ahora no» (3).
7. **Nada se instala ni se publica sin que Toxic la juegue** con WoW cerrado para instalar, la lista de compuertas a la
   mano y `leer_juego.py --detalle` después: 0 errores, 0 bloqueos (visibles y silenciosos).

## Fuentes
Los ocho análisis de la primera ronda, que vivirán en `docs/notas-1.7.7/`:
- `analisis-1-chat.md` — pestañas del chat: API del juego, chat guardado, opciones y candidatos.
- `analisis-2-cuadritos.md` — cuadritos de Curación: ΔE00, tabla de tonos, opciones y maquetas.
- `analisis-3-recuadro.md` — el ícono que flota: causa, 18 estados, dueño único.
- `analisis-4-seguir-misiones.md` — seguir misiones: hechos, problemas y candidatos.
- `analisis-5-social.md` — inventario social y candidatos.
- `analisis-6-juego-real.md` — lo guardado del juego de Toxic: líneas base B1–B17.
- `analisis-7-banco-reglas.md` — reglas, API restringida y secreta, fidelidad del banco, guardianes.
- `analisis-8-pendientes.md` — pendientes y promesas que tocan la 1.7.7.

Más los tres diseños (recuadro, pestañas, cuadritos), su revisión en contra, las 20 mejoras y su revisión en contra (dos
lotes). Las maquetas se copiarán a `docs/notas-1.7.7/` desde
`C:/Users/FER15/AppData/Local/Temp/claude/s/000783018772/scratchpad/analisis-1.7.7/` (`maqueta-*.png` y
`w2/maqueta-w2-*.png`).
