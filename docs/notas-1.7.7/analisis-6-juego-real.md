# 6 · Juego real: lo que dice el territorio (análisis para la 1.7.7)

> Área «6-juego-real». **Solo lectura**: no se cambió nada del repositorio ni del juego.
> Lectura del 13/12/2026. Lo último que guardó el juego es del **13/12 04:23**; el juego está **abierto ahora** (`WTF/Config.wtf` escrito a las 14:58), así que lo que se esté jugando hoy todavía no está aquí.
> Privacidad: sin nombres de personajes, reinos, cuentas ni de otros jugadores. Las rutas del juego van como `WTF/Account/<cuenta>/…` y `WTF/Account/<cuenta>/<reino>/<personaje>/…`.
> Cada HECHO lleva evidencia (archivo:línea, o comando y lo que salió). Lo que es interpretación va marcado **(I)**. Lo que no pude comprobar está en «Supuestos».

---

## 0. En corto

1. **La base real es de la 1.7.0–1.7.2.** La 1.7.3 y la 1.7.4 no tienen ni una entrada al juego; la 1.7.5, un minuto; la 1.7.6 está instalada y sin jugar. Todo lo publicado desde la 1.7.3 no se ha visto en el juego.
2. **El caso del botón, tal cual lo describe Toxic, está en sus datos:** el 12/12 a las 20:56 cerró el recuadro con su «×» («Guardé tu guía»), el recuadro siguió cerrado (`ui.shown = false`) y tenía **4 objetos que empiezan misión** en las bolsas. El código manda los botones «sueltos a su lugar» cuando el recuadro se esconde: el botón se queda en pantalla, brillando.
3. **Chat:** 2 pestañas a la vista. «General» recibe **48 tipos de mensaje**, el canal de la comunidad y 10 canales de zona; «Registro de combate», 6 tipos. Hay **2 ventanas creadas y abandonadas («Clan» y «Hermandad»)**, cerradas y sin ningún tipo. Alfa no crea pestañas ni mueve mensajes: solo las viste. Quedan 7 ranuras libres de 10.
4. **Cuadros de grupo:** Curación está toda de fábrica y su página no se abrió en los 3 días medidos. Con la intensidad «normal», la diferencia de color mínima entre clases es 11,5 (CIEDE2000). Con la mezcla de clases de sus 68 compañeros, en un grupo de 5 el 36 % de los cuadros comparten color con otro, y en uno de 20 el 89 %. Con 9 clases, desde 10 personas siempre hay colores repetidos: **el color solo nunca va a bastar**.
5. **Lo social real:** juega en grupo casi diario con desconocidos (61 de 68 compañeros, una sola vez), grupos de 5 como mucho, ninguna banda, **sin hermandad** (Alfa la vio vacía) y con un canal de comunidad. Como mucho 2 usuarios de Alfa en su facción. Por eso, lo de Alfa que depende de que otros usen Alfa casi nunca aplica.
6. **Seguir misiones:** «Mis misiones» es la página más abierta (39). Su ritmo real es **×2,04** del planeado (211 s contra 103 s por paso). Hay **dos ajustes que se pisan** para lo que muestra el recuadro: en su estado, «Mostrar más» del menú del recuadro no hace nada. El recuadro, sus botones seguros y el chat **no se miden**.

---

## 1. Cómo se obtuvo (todo de solo lectura)

| Qué | Comando o fuente | Salida |
|---|---|---|
| Resumen del juego | `.venv/Scripts/python -I -X utf8 tools/leer_juego.py --detalle` | 94 líneas, sale 0 |
| Lo guardado por Alfa | volcado de `SavedVariables/Alfa.lua` y `Alfa_Nucleo.lua` (cuenta y personaje) a JSON en el scratchpad con un script propio (lupa) | se borró al terminar porque tenía nombres |
| Ajustes contra fábrica | comparación de `AlfaDB.settings` con `tools/banco/referencia/fabrica.json` (947 rutas) | §7 |
| Chat | `chat-cache.txt` del personaje resumido sin nombres; `Config.wtf` y `config-cache.wtf` buscados por CVars del chat | §6 |
| Código del juego | `git -C referencia/wow-ui-source show HEAD:<ruta>` y `git grep` | §6 |
| Color | CIEDE2000 con la tabla de clases de Alfa (`src/Alfa_Nucleo/Kit/Comun.lua:80-83`), las intensidades de `src/Alfa_Curacion/Color.lua:33-37` y la mezcla de clases de sus 68 compañeros (Monte Carlo) | §9 |

---

## 2. Versión, sesiones, errores y bloqueos (a)

| Hecho | Evidencia |
|---|---|
| La 1.7.6 está instalada y todavía no se juega. Lo último guardado es de la 1.7.5 | `leer_juego.py --detalle`, sección 1 |
| Un personaje con Alfa: guerrero de nivel 37 | ídem |
| Últimas 10 entradas: 2 con la 1.7.0 (4 h 26 min), 3 con la 1.7.1 (4 h 34 min), 4 con la 1.7.2 (2 h 45 min) y 1 con la 1.7.5 (1 min). **Ninguna con la 1.7.3 ni la 1.7.4** (salieron el 12/12 y el 13/12, después de la última entrada con la 1.7.2) | ídem; `AlfaNucleoDB.medidas.entradas` (anillo de 10) |
| La temporada de Lya termina el 12/12 (22 días de juego, 129 misiones, 189 muertes, 5 mazmorras) | personaje `Alfa_Nucleo.lua:5440` (`lya.temporada`) |
| Errores con la 1.7.x: **0**. Quedan 6 viejos (1.3.7–1.3.9; el último, el 24/11, `Alfa_Rutas/Rastreador.lua:1007`, la velocidad secreta, 8 veces) | `leer_juego.py`, sección 2 |
| Bloqueos con la 1.7.x: **0**. Queda 1 viejo (1.6.1, 10/12): `AlfaKitDialogo:SetPropagateKeyboardInput()` | ídem |
| Fallas atrapadas por `N.Intentar`: 0 | ídem |
| **Nada de chat, grupo, Curación, botones ni recuadro** aparece en errores ni bloqueos de la 1.7.x | ídem |

---

## 3. Fluidez y medidas (a)

`c10` = cuadros en que los addons de Alfa pasaron de 10 ms (perfilador del juego, `src/Alfa_Nucleo/Medidas.lua:23, 68`). «Jugando» = fin − entrada (`Medidas.lua:363, 388, 404`).

| Entrada | Versión | Horas | c10 jugando | c10/h | c50 jugando | Tirones ≥ 25 ms (causa) | ¿Grupo? (I) |
|---|---|---|---|---|---|---|---|
| 11/12 00:48 | 1.7.0 | 1,10 | 6 | 5 | 0 | ninguno | no |
| 11/12 16:39 | 1.7.0 | 3,34 | 95 | 28 | 1 | 297 (tarea `rutas.ciudadEmpezar`), 46, 45, 45 (paquete Alfa_Datos), 41, 41 (PLAYER_EQUIPMENT_CHANGED) | sí |
| 11/12 20:05 | 1.7.1 | 1,63 | 25 | 15 | 1 | 55, 39, 36 (al tocar la ventana de Alfa) | sí |
| 11/12 21:44 | 1.7.1 | 0,22 | 7 | – | 0 | ninguno | – |
| 11/12 22:00 | 1.7.1 | 2,72 | 54 | 20 | 2 | 71, 59, 38, 32, 30, 25 (al tocar la ventana de Alfa) | sí |
| 12/12 18:14 | 1.7.2 | 0,18 | 10 | – | 0 | 50 (al tocar la ventana de Alfa) | – |
| 12/12 18:30 | 1.7.2 | 0,46 | 28 | 60 | 1 | 60 (PLAYER_EQUIPMENT_CHANGED), 33, 31 en pelea, 30 (PLAYER_REGEN_DISABLED) en pelea, 43 (PLAYER_ENTERING_WORLD) | sí |
| 12/12 18:59 | 1.7.2 | 1,58 | 158 | **100** | 7 | 97, 74, 71, 68, 64, 48 (todos de Alfa_Nucleo, sin causa; uno con −47,3 MB) | sí |
| 12/12 20:34 | 1.7.2 | 0,53 | 9 | 17 | 0 | 41 (al tocar el mapa de Alfa), 28 | sí |
| 13/12 04:22 | 1.7.5 | 0,01 | 1 | – | 0 | ninguno | – |

- Evidencia: `leer_juego.py`, sección 3; `AlfaNucleoDB.medidas.entradas[n].entrada/fin/tirones`. La columna «¿Grupo?» sale de las horas en que se guardaron sus compañeros (`AlfaNucleoDB.manada.companeros[*].t`), así que es **(I)**.
- **Mediana: 20 cuadros > 10 ms por hora** (7 entradas de 0,4 h o más; rango 5–100).
- **29 tirones de 25 ms o más en 11,8 h** (tope de 6 por entrada): 12 sin causa, 10 al tocar la ventana de Alfa (25–71 ms: 9 con la 1.7.1 y 1 con la 1.7.2), 2 PLAYER_EQUIPMENT_CHANGED y uno de cada uno: `rutas.ciudadEmpezar` (297 ms), paquete Alfa_Datos, PLAYER_REGEN_DISABLED, PLAYER_ENTERING_WORLD y mapa de Alfa. 2 fueron en pelea. Mediana: 45 ms. **Ninguno se atribuye a eventos de misiones, chat ni grupo.**
- La entrada del 12/12 18:59 es la peor: c10 100/h, 7 cuadros > 50 ms, memoria de Alfa de 53,3 a 87,7 MB, trabajo de fondo de 33,4 ms (`Alfa_Rutas/Tareas.lua «hacer:mirar»`). Es la única en que **Curación** está entre los 5 addons de Alfa que más memoria usan (3,9–4,3 MB, `memFinA` y `serie`).
- **(I)** No hay prueba de que estar en grupo cueste: las entradas del 11/12 16:39 y 22:00 y la del 12/12 20:34 también tuvieron grupo, con 28, 20 y 17 por hora. El tirón con −47,3 MB parece una recolección de basura después de crecer 34 MB.
- **(I)** Los tirones «al tocar la ventana de Alfa» bajaron de 9 (1.7.1, 4,4 h) a 1 (1.7.2, 2,7 h): la tanda de velocidad de la 1.7.2 se nota. Desde la 1.7.3 no hay medidas.

---

## 4. Qué usa de Alfa (a)

Medido desde el 11/12 17:28: 3 días de juego, 7 entradas y 42 veces que abrió Alfa (`leer_juego.py`, sección 7; `src/Alfa_Nucleo/Uso.lua`).

| Páginas que abre | Veces |
|---|---|
| Mis misiones | **39** |
| Planes | 19 |
| Mis oficios, Mi manada | 7 cada una |
| Inicio, Talentos | 5 cada una |
| Enciclopedia | 4 |
| Ajustes: Estilo y sonido | 1 |
| **Sin abrir:** Mazmorras, Juntar, Pescar, Vender y subastar, Combate, **Curación**, Bolsas, Cómo voy, Lya | 0 |

- Botones: un renglón de «Tus misiones» 18, «Entregar lo listo» 3, «Seguir» (Mi manada) 2, «Tus misiones» 2, «Aplicar» (Talentos) 1.
- Nunca tocados en «Mis misiones»: **«Misiones cerca» y «Misiones de tu grupo»**. En «Mi manada», ninguno de sus 12 botones (Abrir mi guarida, Llamar a la manada, Cambiar de plano…).
- **Lo que no se mide:** `Us.Clic` solo cuenta botones del Kit que viven en una página (`Uso.lua:159-165`). No entran el recuadro, su «×», su menú, los botones seguros del paso (objeto, blanco, piedra, raro), la flecha ni el chat.
- **El conteo `usados` tampoco ve el recuadro.** «Lo más usado» (`src/Alfa_Bienvenida/Usados.lua:187-190`) anota un cambio de ajuste solo si `N.PidioJugador()`: un clic en la ventana de Alfa o en una ventana del Kit (`src/Alfa_Nucleo/Entrada.lua:89-95, 137-140`). El recuadro se crea con `CreateFrame("Frame", "AlfaRastreador", …)` (`src/Alfa_Rutas/Rastreador.lua:2180`) y no está en `K.VENTANAS` (`src/Alfa_Nucleo/Kit/Ventanas.lua:228-233`), así que cerrarlo con su «×» no se anota.
- `usados["ui.shown"] = { n = 93, último 12/12 19:42 }` (cuenta `Alfa_Nucleo.lua:19460-19463`). **No son 93 cierres:** `B.PonerAjuste` emite `SETTING_CHANGED` aunque el valor no cambie (`motor/Alfa/Base/Ajustes.lua:120-133`), y muchas acciones de la ventana escriben `ui.shown = true` al empezar algo (`src/Alfa_Rutas/Base.lua:398`, `EnCurso.lua:210, 404`, `src/Alfa_Nucleo/Nucleo.lua:232`, `Rastreador.lua:4480`). Lo único seguro: **93 veces una acción suya en una ventana de Alfa (o un /alfa) escribió si la guía se ve**.

## 5. Lo que falta confirmar en el juego

De 11 puntos: 3 SÍ (comisión de la subasta, tranvía de Forjaz, botín de la zona), 2 NO (el buscador de grupos del juego no deja armar grupo para ninguna de 15 misiones; un trabajo de fondo de 16 ms) y 6 sin ver (`leer_juego.py`, sección 5).
- «Cuántos de tu hermandad usan Alfa» (`id = "manada.lobos"`) solo aplica con hermandad (`src/Alfa_Manada/Censo.lua:576-579`, `aplica = conHermandad()`), y Alfa lo vio sin hermandad (`hermandadVista = false`, personaje `Alfa_Nucleo.lua:1934`; significado en `src/Alfa_Manada/Bienvenida.lua:54-61`). **En su estado de hoy, nunca se va a poder confirmar.**

---

## 6. El chat de su juego (b)

### 6.1 Ventanas (`WTF/Account/<cuenta>/<reino>/<personaje>/chat-cache.txt`, guardado el 13/12 04:23)

| # | Nombre | Línea | Estado | Tipos de mensaje | Canales |
|---|---|---|---|---|---|
| 1 | General | 113 | pestaña 1, a la vista | **48**: sistema, decir, emote, gritar, susurros, grupo y líder, banda (3), hermandad, oficial, PNJ (6), errores, ausente, no molestar, ignorados, campos de batalla (3), facción, habilidad, botín, dinero, canales, logros (2), Battle.net (6), monedas, mascotas, instancia (2), botín de hermandad, honor, ping, sucesos de encuentro, Discord de la hermandad, apariencias | 1 de comunidad; 10 canales de zona marcados (máscara 105619690356739) |
| 2 | Registro de combate | 180 | pestaña 2 | 6: abrir, oficios, mascota, **experiencia ganada**, honor ganado, combate varios | – |
| 3 | Voz | 204 | escondida | 1: VOICE_TEXT | – |
| 4 | **Clan** | 223 | **cerrada** (no está en el dock ni a la vista), sin candado, letra 18, opacidad 63/255, se movió alguna vez | **0** | 0 |
| 5 | **Hermandad** | 244 | **cerrada**, sin candado, letra 18, opacidad 63/255 | **0** | 0 |
| 6–10 | (sin nombre) | 262–330 | libres | 0 | 0 |

- Los 94 colores de tipo de mensaje dicen «N» (ningún tipo con nombres del color de la clase) (`chat-cache.txt`, líneas `COLOR`).
- El registro de combate usa el filtro «Mis acciones» (de dos: «Mis acciones» y «Me afecta»; `currentFilter = 1`) (`SavedVariables/Blizzard_CombatLog.lua` del personaje). Es «la pestaña de los registros de las acciones» de la que habla Toxic.
- **CVars del chat: ninguna puesta.** `chatStyle`, `whisperMode`, `showTimestamps` y `chatClassColorOverride` no aparecen en `WTF/Config.wtf` (`grep -c` → 0) ni en `config-cache.wtf`: rigen los valores de fábrica del cliente, que no se ven desde aquí.
- Addons prendidos (`AddOns.txt`): solo los de Alfa, más `Blizzard_CompactRaidFrames` y `Blizzard_ObjectiveTracker`. Ningún addon de chat de terceros.

### 6.2 Cómo se comporta el juego (código de la UI, rama forever)

| Hecho | Evidencia |
|---|---|
| Una ventana nueva sin `noDefaultChannels` recibe **8 tipos revueltos**: decir, gritar, **hermandad**, susurros, susurros de Battle.net, grupo, líder del grupo y canales | `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:706-741` (`FCF_OpenNewWindow`) |
| Una ventana nueva queda sin candado y con opacidad `DEFAULT_CHATFRAME_ALPHA = 0.25` (= 63/255): justo como «Clan» y «Hermandad» | ídem :22, :721-722 |
| Al crearla, el juego le borra el historial de la caja de escribir y la vuelve la «última activa» (`ClearHistory`, `SetLastActiveWindow`) | ídem :744-754 |
| Cerrar una ventana (`FCF_Close`) le quita todos sus tipos y canales: por eso «Clan» y «Hermandad» quedaron con 0 | ídem :1766, :1795-1796 |
| Como mucho, **10 ventanas**. La siguiente libre es la primera después de las reservadas que no esté a la vista ni en el dock: aquí, la 4 | `Blizzard_APIDocumentationGenerated/ChatConstantsDocumentation.lua:214` (`MaxChatWindows = 10`); `Blizzard_ChatFrameBase/Shared/FloatingChatFrame.lua:26-34`; `ChatInfoDocumentation.lua:275` (`GetNumReservedChatWindows`) |
| La hora y el color por clase en el chat son ajustes del juego (`showTimestamps`; `chatClassColorOverride`: "0" siempre por clase, "1" nunca, otro valor = por tipo) | `Blizzard_SettingsDefinitions_Frame/Social.lua:170, 183, 215`; `Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:860-910` |

### 6.3 Alfa y el chat hoy

| Hecho | Evidencia |
|---|---|
| Alfa **no crea pestañas ni cambia qué recibe cada una**: 0 llamadas a `FCF_OpenNewWindow`, `AddMessageGroup`, `AddChannel`, `SetChatWindowName/Size/Shown` | `grep -rn` en `src` y `motor` → sin resultados |
| `Comodidades/Chat.lua` solo **viste**: paneles, pestañas, caja y letra. Se engancha a `FCF_OpenNewWindow`, `FCF_OpenTemporaryWindow` y `FCF_DockUpdate` para vestir las nuevas. Su regla: nada se reemplaza ni se escribe en marcos de Blizzard, porque la caja de escribir ejecuta comandos seguros (`/cast`) | `src/Alfa_Comodidades/Chat.lua:1-25, 272-279` |
| «Tu chat» de Comodidades: hora, nombres del color de su clase, copiar, susurros guardados, filtro de spam, flechas y copiar el nombre. **Todo de fábrica en su cuenta** (hora, clase, spam, susurros, flechas y botones apagados; estilo del chat prendido, opacidad 0,7) | `src/Alfa_Comodidades/Pagina.lua:67-97`; comparación con `fabrica.json` |
| Lo que Alfa escribe va a `DEFAULT_CHAT_FRAME` (General): `N.Escribir = B.Escribir` (`motor/Alfa/Base/Varios.lua:20-24, 85`), al que llega `N.Imprimir` (`src/Alfa_Nucleo/Nucleo.lua:641-675`, 509 llamadas en `src`). Hay 13 menciones directas a `DEFAULT_CHAT_FRAME` en 9 archivos | `grep -rn "DEFAULT_CHAT_FRAME"` |
| Solo, o en grupo sin `party.chat`, **cada línea de tus misiones** (metas, «lista para entregar», «¡Misión completada!») sale en General sin esperar. Ningún ajuste lo apaga; solo se calla en banda | `motor/Alfa/Quests/PartyChat.lua:13-20, 203-216, 456` |
| Con `party.chat` en grupo, las líneas van al chat del grupo, una cada 1,5 s, y con `chatEcho` también a General | `PartyChat.lua:217-235` |

---

## 7. Ajustes de Alfa frente a fábrica (c)

Fuente: `WTF/Account/<cuenta>/SavedVariables/Alfa.lua` (`AlfaDB.settings`, que solo guarda lo que no es de fábrica), comparado con `tools/banco/referencia/fabrica.json`.

### 7.1 Cambiados (guardado ≠ fábrica)

| Área | Ajuste | Fábrica → suyo | Línea (cuenta `Alfa.lua`) |
|---|---|---|---|
| Recuadro | `ui.shown` | true → **false** | 194 |
| Recuadro | `ui.compact` | false → **true** | 195 |
| Recuadro | `rutas.seguimientoCompleto` | false → **true** | 206 |
| Recuadro | `ui.skin` «fogata», `ui.classAccent` true, `ui.matchAccent` false, `ui.bgColor` propio | – | – |
| Grupo | `party.chat` | false → **true** | 221-232 |
| Grupo | `party.chatOnlyNeeded` | false → true | 223 |
| Grupo | `party.chatHideOthers` | false → true | 224 |
| Grupo | `party.panel` | true → **false** (y `panelPos` movido) | 222 |
| Grupo | `partyChatTold = true`: **Alfa ya mandó al menos una línea al chat de su grupo** (solo se marca después de un envío real) | – | 58; `PartyChat.lua:196-200, 231` |
| Manada | `manada.capaGrupo`, `manada.capaJauria` | true → false | 161 |
| Manada | `manada.compartir` | false → true | 162 |
| Rutas | `rutas.mapaGrupo` («Misiones de tu grupo en el mapa») | true → **false** | – |
| Rutas | `rutas.horarios` false, `rutas.cerrarCiudad` true | – | – |
| Comodidades | `qol.hideQuestTracker` («ocultar el seguimiento del juego») | false → **true** | 145 |
| Comodidades | `qol.questLevelWindow` | 5 → 2 | – |
| Comodidades | 14 de «Alfa lo hace por ti»: aceptar amigos al grupo, resucitar, invocación, ligar, liberar en JcJ, comprar metas, tomar vuelos, recompensa sola y equiparla, reparar con la hermandad, misiones bajas, objetivos en el minimapa, ocultar errores, `guideDim` | false → true | – |
| Bienvenida | `bienvenida.modo` | «sencillo» → «completo» (migración 3) | 252 |
| Lya | `lya.aullidoMision` | false → true | – |

### 7.2 De fábrica (no los tocó)

- **`curacion.*` completo:** activo, `colorModo = "clase"`, `colorIntensidad = "normal"`, `colorClase`, `ocultarBlizzard` (esconde los cuadros de grupo del juego), solo en grupo, 84×32, 5 por columna. `AlfaNucleoDB.curacion = {}` (los cuadros nunca se movieron). Preajuste del personaje: «buffs» (personaje `Alfa_Nucleo.lua:615`).
- `qol.buttonDock`, `qol.itemButton`, `qol.questLoot`, y los botones de blanco, piedra y raro: prendidos.
- `rutas.rastreador*` (ancho 344, escala 1, esencial, opacidad 1); `ui.combat = "show"`; `ui.instance = "hide"`.
- Todo lo de «Tu chat» (§6.3).

### 7.3 Quién cambió qué

- **Perfil elegido: «Alfa lo hace por ti»** (`perfil = "manada"`, cuenta `Alfa_Nucleo.lua:19433`). Ese perfil prende aceptar, entregar, recompensas, vuelos, resucitar, invocar, grupo con amigos y liberar (`src/Alfa_Bienvenida/Pasos.lua:420-427`): explica casi todos los `qol` cambiados.
- `party.chat` es la tarjeta «chatGrupo» de los extras del asistente (`Pasos.lua:294`, `M.EXTRAS`). La migración 2 solo prende `party.chatEcho` (`Pasos.lua:351-356`).
- `comodidades.colores/cuadro/minimapa/probador/silenciarErrores = false` vienen de la migración 1 (`M.ANTES_APAGADAS`, `src/Alfa_Comodidades/Comodidades.lua:97`), no de él. `colores` son los colores de clase de **su** marco y el del objetivo, no los del grupo (`Pagina.lua:150-153`).
- La migración 14 («calma») solo toca `nucleo.tope`, anuncios, `manada.rezagados` y `lya.frecuencia` (`src/Alfa_Nucleo/Momentos.lua:1633-1655`). No explica `party.*`, `manada.capa*`, `rutas.mapaGrupo`, `ui.compact` ni `seguimientoCompleto`.
- Lo que anotó `usados` (sus clics desde el 23/11, 1.3.8): `ui.shown` 93, `pantallas.moverMundo` 4, `mundo.limpio` 3, `inicio.horaMin` 2, `pantallas.auto` 2, `pantallas.moverInterfaz` 2, `gear.spec` 1, `pantallas.activo` 1, `pesca.jauria` 1 y `rutas.cerrarCiudad` 1 (cuenta `Alfa_Nucleo.lua:19435-19463`). **(I)** `party.*`, `manada.capa*`, `ui.compact` y `seguimientoCompleto` se cambiaron antes del 23/11 o con el asistente o el perfil.

### 7.4 Un choque que deja un botón muerto

- `compacto()` = `seguimientoCompleto ~= true` **o** `ui.compact == true` (`src/Alfa_Rutas/Rastreador.lua:248-251`). «Modo compacto» (`motor/Alfa/UI/Options.lua:458`) le gana siempre a «Mostrar más en el seguimiento» (`src/Alfa_Rutas/Pagina.lua:372`).
- El menú del recuadro escribe `seguimientoCompleto = compacto()` (`Rastreador.lua:579-580`). Con sus dos ajustes prendidos, «Mostrar más» escribe true sobre true: **el recuadro no cambia y el menú sigue diciendo «Mostrar más»**.

---

## 8. El caso del botón del objeto (hechos, en orden)

1. **12/12 20:56:** «Guardé tu guía» (personaje `Alfa_Nucleo.lua:1087-1100`, `momentos.recientes`). Ese aviso solo lo da la «×» del recuadro (`Rs.OcultarConAviso`, `Rastreador.lua:554-560`; botón en `:2221`).
2. Desde entonces y hasta el último guardado: `ui.shown = false` (cuenta `Alfa.lua:194`). No hay `AlfaCharDB.hidden` (Alfa no estaba oculto entero).
3. **4 objetos que empiezan misión** en las bolsas, listos para tomar: `AlfaCharDB.qol.questLoot.seen` con 4 entradas (un objeto clásico y tres de Forever), `seq = 12` (12 detectados desde la 1.5.0) (personaje `Alfa.lua:162-171`). `used` está vacío, pero eso no prueba que nunca use el botón: lo usado se borra cuando el objeto sale de las bolsas (`src/Alfa_Comodidades/Empieza.lua:112-113`).
4. **El código:** al esconderse el recuadro (`OnHide`, `Rastreador.lua:2511-2514`) se llama `desacoplar()`, que manda los botones a su lugar suelto. La excepción es en pelea con el recuadro escondido solo por la pelea (`Rastreador.lua:1981-1988`; cabecera de `src/Alfa_Comodidades/Botones.lua:30-31`: «sin él, sueltos en su lugar»). El botón del objeto solo se esconde con «Ocultar Alfa» (`local visible = not N.Oculto()`, `Botones.lua:912`; `motor/Alfa/Base/Capa.lua:7, 35`). Su lugar suelto está guardado en `AlfaCharDB.qol.buttonPos` (personaje `Alfa.lua:179-184`).
5. Mientras haya uno de estos objetos, el botón **brilla en bucle** (animación `BOUNCE`, `Botones.lua:713-730`), y no hay forma de apartarlo: `Empieza.lua` solo tiene `Revisar`, `Actual` y `Usado` (`:89, :121, :126`).
6. La fila de botones comparte con el recuadro **solo el lugar**. `Bt.Acoplar` acomoda, nada más (`Botones.lua:392-404`); no hay `SetAlpha` en `Botones.lua`, y `Rs.Atenuar` solo cambia la opacidad del recuadro (`Rastreador.lua:1940-1943`). Si el recuadro se atenúa o se esconde al entrar a una mazmorra (`ui.instance = "hide"`), los botones no lo siguen.
7. `qol.hideQuestTracker = true` (cuenta `Alfa.lua:145`): con el recuadro cerrado **no le queda ningún seguimiento de misiones en pantalla**, pero el botón sí.

---

## 9. Colores de los cuadros de grupo (cálculo)

- Barra = color de clase × k + base (`src/Alfa_Curacion/Marcos.lua:558-563`). En «normal», k = 0,5 y base = 0,04 (`Color.lua:33-37`). El fondo es color × 0,1 + 0,02. **El nombre siempre es blanco** (0,96; 0,97; 0,98) con contorno (`Marcos.lua:374-377`).
- En mazmorras la clase puede llegar secreta. Entonces el color no se puede multiplicar y «se apaga con la opacidad» (`Color.lua:29-30`): ahí el color distingue todavía menos.
- Diferencia de color entre las 9 clases (CIEDE2000; menos de 10 casi no se nota de reojo y de 20 en adelante se nota bien; esos umbrales son **(I)**):

| Intensidad | Mínimo (par) | 2.º | 3.º | Mediana | Luminosidad L* |
|---|---|---|---|---|---|
| apagado | 10,3 (Cazador–Pícaro) | 10,6 (Chamán–Brujo) | 12,4 (Guerrero–Druida) | 25,3 | 23–46 |
| **normal (la suya)** | **11,5 (Chamán–Brujo)** | 12,8 (Cazador–Pícaro) | 13,5 (Guerrero–Druida) | 29,0 | **28–57** |
| vivo | 14,0 | 14,6 | 15,0 | 34,5 | 38–77 |
| color del juego, sin apagar | 16,2 | 16,5 | 16,5 | 40,1 | 48–100 |

- Con la mezcla de clases de sus 68 compañeros (paladín 10, cazador 13, chamán 8, pícaro 8, druida 7, sacerdote 7, brujo 6, guerrero 5, mago 4), con él de guerrero:

| Tamaño | Colores distintos (promedio) | Cuadros con el color de otro | Grupos con algún repetido |
|---|---|---|---|
| 5 | 4,1 | **36 %** | **72 %** |
| 10 | 6,2 | 65 % | 100 % |
| 20 | 8,0 | **89 %** | 100 % |
| 40 | 8,8 | 98 % | 100 % |

- **Principio:** hay 9 clases. Desde 10 personas, algún color se repite siempre (palomar), y la misma clase da el mismo color. Subir la intensidad no basta (el máximo posible es 16,2). Para que cada cuadro se vea distinto hace falta **otro rasgo además del color**, o un color por persona en vez de por clase.
- Que no los distinga no es por gusto: no conoce las opciones. La página de Curación no se abrió en los 3 días medidos (§4) y todo sigue de fábrica (§7.2).

---

## 10. Lo social en su territorio

| Hecho | Evidencia |
|---|---|
| 68 compañeros distintos desde el 28/11; **61 solo una vez**; uno, 13 veces | `AlfaNucleoDB.manada.companeros` (cuenta `Alfa_Nucleo.lua:5272`), campo `veces` |
| Grupo en casi todos los días de juego: última vez con 6, 14, 1, 1, 3, 9, 10, 4, 10 y 10 compañeros (28/11 → 12/12) | ídem, campo `t` |
| 9 clases distintas, de los dos bandos | ídem, campo `clase` |
| Grupos de 5 como mucho: mazmorras con 3–4 que recogen botín; **ninguna banda** registrada | datos de mazmorras y de botín del personaje |
| **Sin hermandad** cuando Alfa la revisó (`hermandadVista = false`) | personaje `Alfa_Nucleo.lua:1934`; `src/Alfa_Manada/Bienvenida.lua:54-61` |
| 1 canal de comunidad en General (y el último club elegido) | `chat-cache.txt:113-178` |
| Como mucho **2 usuarios de Alfa** vistos en su facción (12/12) | cuenta `Alfa_Nucleo.lua:352-360` (`jauria.bandos.<facción>.max = 2`) |
| Buscador de grupos de Alfa: 0 búsquedas; el juego no deja crear grupo para sus misiones | cuenta `Alfa_Nucleo.lua:5236-5244` (`gruposJuego`) |
| Funciones de grupo apagadas o sin uso: panel del grupo apagado, «Misiones de tu grupo en el mapa» apagado, «Misiones de tu grupo» 0 clics, Mi manada con 12 botones sin tocar | §4 y §7.1 |

**(I)** Su vida social real es grupos de desconocidos, susurros y su comunidad. Lo que Alfa hace para la hermandad o entre usuarios de Alfa (red oculta, panel del grupo, censo, citas) casi nunca le aplica. Las mejoras que más va a sentir son las que **funcionan con cualquiera**: el chat, los cuadros y el botón.

## 11. El ritmo con las misiones

| Hecho | Evidencia |
|---|---|
| Ritmo por paso: promedio de **367 s** (105 medidas; más de 15 min no cuenta) | personaje `Alfa_Nucleo.lua:131-137` (`rutas.ritmo`); `src/Alfa_Rutas/Hora.lua:21-24, 34` |
| Real contra lo planeado: **211 s contra 103 s → ×2,04** (26 medidas; `Hora.Factor` lo deja entre 0,5 y 3) | ídem; `Hora.lua:286-291, 38` |
| Experiencia por hora: 4 434 (23 días, 88 h 29 min) | `leer_juego.py`, sección 4 |
| Misiones: 129 en 22 días (Lya). Récord: 30 el 11/12 por Lya, 33 por Inicio. Los dos cuentan distinto: Inicio pone todo el día en el que empezó la sesión, Lya usa el día del calendario | personaje `lya.temporada`/`lya.record`; `tools/leer_juego.py:386-405` |

## 12. Avisos que repiten

- 12/12: «Lo que llevas vale…» **5 veces entre 19:43 y 20:28** (una por visita al comerciante o a la subasta, `src/Alfa_Comercio/AlVender.lua:14-15, 101`). A las 19:50 salió «¿Callo estos?» (personaje `momentos.recientes`).
- `kit.preguntoCallar = { comercio = true, ruta = true }` (cuenta `Alfa_Nucleo.lua:3134-3138`): alguna vez cerró con la «×» tres avisos seguidos de Comercio y tres de la Ruta en una sesión (`src/Alfa_Nucleo/Kit/Ventanas.lua:1200-1226`).

---

## 13. Líneas base para los KPI (los números de hoy)

| # | KPI | Hoy | Evidencia | Meta propuesta | Cómo se mide después |
|---|---|---|---|---|---|
| B1 | Botones de Alfa a la vista, fuera de pelea, con el recuadro cerrado por ti | hasta 4 tipos (objeto, blanco, piedra, raro); en su último guardado, el del objeto brillando con 4 pendientes | §8 | **0**, y vuelven con el recuadro | prueba del banco + contador local |
| B2 | Formas de apartar un objeto que empieza misión sin usarlo ni tirarlo | 0 | `Empieza.lua:89-132` | 1 clic | banco |
| B3 | Pestañas de chat a la vista | 2 | `chat-cache.txt:113, 180` | las que él quiera (hay 7 libres) | `chat-cache.txt` |
| B4 | Tipos de mensaje en General | 48 + 1 comunidad + 10 de zona | `chat-cache.txt:113-178` | lo que él decida sacar | `chat-cache.txt` |
| B5 | Pestañas creadas y abandonadas | 2 («Clan», «Hermandad», con 0 tipos) | `chat-cache.txt:223, 244` | 0 | `chat-cache.txt` |
| B6 | Pasos para tener una pestaña solo de X | ≈12 con el menú del juego **(I)**: crear y nombrar ~3, quitar los 7 tipos que no son de X, quitar el canal; sacarlo de General es aparte | `FloatingChatFrame.lua:706-741` | ≤ 2 clics en Alfa | banco (clics de la prueba) |
| B7 | Segundos desde entrar a un grupo hasta tener la pestaña «Grupo» | no existe | – | ≤ 2 s fuera de pelea; en pelea, al terminar | banco + juego |
| B8 | Líneas de Alfa que caen en General | 100 % | `Varios.lua:20-24`; `PartyChat.lua:203-216` | 0 % si eligió otra pestaña (de fábrica, igual que hoy) | contador local |
| B9 | Cuadros de grupo que comparten color con otro | 36 % en 5 · 65 % en 10 · 89 % en 20 · 98 % en 40 | §9 | **0 % sin otro rasgo que los separe** | foto del banco + captura suya |
| B10 | Diferencia de color mínima entre clases (ΔE2000, «normal») | 11,5 | §9 | ≥ 20 entre vecinos, o un rasgo por lugar | cálculo |
| B11 | Ajustes para «cuánto muestra el recuadro» / cuántos no hacen nada en su estado | 2 (+1 en el menú) / 1 | §7.4 | 1 / 0 | banco |
| B12 | Ritmo real contra el plan | ×2,04 (26); 367 s por paso (105) | §11 | que la 1.7.7 no lo empeore | `Hora.Factor()` |
| B13 | Cuadros > 10 ms por hora jugando | mediana 20/h (5–100) | §3 | ≤ 20/h, también en grupo | `/alfa rendimiento` / `medidas` |
| B14 | Tirones ≥ 25 ms sin causa | 12 de 29 | §3 | 0 sin causa en lo nuevo | `medidas` |
| B15 | Clics que se miden en el recuadro, sus botones y el chat | 0 (no se cuentan) | `Uso.lua:159-165`; `Entrada.lua:89-95` | se cuentan (solo en su computadora) | `N.Uso` |
| B16 | Tarjetas «Lo que llevas vale…» por rato | 5 en 45 min | §12 | ≤ 1 cada 15 min, salvo que cambie mucho lo que llevas | `momentos.recientes` |
| B17 | Experiencia por hora | 4 434 | §11 | no bajar | `leer_juego.py` |

---

## 14. Lo que NO se puede saber desde aquí (solo Toxic, en el juego)

1. **Cómo se ve la 1.7.6** (y la 1.7.3 a la 1.7.5): no hay sesiones. Lo que esté jugando ahora se guarda al salir o con `/reload`; después hay que volver a correr `leer_juego.py`.
2. Qué son «los cuadritos»: **supuesto**, los de Curación de Alfa, porque vienen prendidos y esconden los del juego (§7.2). Falta una captura con 5 o más en su resolución.
3. Si «Hermandad» es la hermandad del juego (hoy no tiene) o su canal de comunidad.
4. Quién creó «Clan» y «Hermandad», cuándo y por qué las cerró. Alfa no fue (§6.3). **Supuesto:** él, con el menú del juego.
5. Los valores de fábrica de las CVars del chat en Forever (`GetCVarDefault` en el juego).
6. Cuántas líneas por hora llegan de cada tipo (grupo, hermandad, canales, Alfa): ni el juego ni Alfa guardan el chat. **Estimación (I):** de 2 a 4 líneas de Alfa por misión, unas 260–520 en 22 días.
7. Cuántas veces cierra el recuadro y en qué situaciones (pelea, mazmorra, ciudad), y si usa el botón del objeto o las bolsas: nada de eso se cuenta (B15).
8. Los colores de clase reales de Forever (`RAID_CLASS_COLORS`/`C_ClassColor` en vivo). El cálculo usa la tabla de respaldo de Alfa.
9. Si crear ventanas de chat desde Alfa contamina la caja de escribir (`/cast` desde esa pestaña). Ver restricciones.
10. Grupos de 20 o más: nunca jugó uno.
11. Por qué el ritmo es ×2,04: el dato no dice qué pasos se atrasan.

---

## 15. Problemas (proceso → síntoma → evidencia → causa probable → impacto → solución de hoy y su límite)

**P1. El botón del objeto se queda al cerrar el recuadro.** Proceso: cerrar la guía para despejar la pantalla. Síntoma: el ícono del objeto que empieza misión (y los de blanco, piedra o raro) sigue en pantalla, suelto y brillando. Evidencia: §8. Causa: diseño de la 1.7.0, «sin recuadro, sueltos» (`Botones.lua:30-31`; `Rastreador.lua:1983-1988, 2511-2514`); la visibilidad del botón solo depende de «Ocultar Alfa» (`Botones.lua:912`). Impacto: algo flotando que no pidió (contra «nada flotando»); con 4 pendientes, brilla siempre. Hoy: «Ocultar Alfa» esconde todo; límite: también la flecha y lo demás.

**P2. El objeto que empieza misión no se puede apartar.** Síntoma: el botón late mientras el objeto esté en las bolsas. Evidencia: `Empieza.lua:89-132`; `Botones.lua:713-730`; 4 pendientes. Causa: solo se va al usarlo, al aceptar la misión o al tirar el objeto. Impacto: ruido constante. Hoy: apagar `qol.questLoot`; límite: se pierde para todos los objetos.

**P3. Todo el chat en una pestaña y las pestañas del juego cuestan.** Síntoma: «los chats como rebujados». Evidencia: §6.1 (48 tipos en General, 2 ventanas abandonadas); §6.2 (la ventana nueva del juego trae 8 tipos revueltos). Causa probable **(I)**: crear una pestaña de un solo tipo pide unos 12 pasos, y la nueva sale igual de revuelta. Impacto: la plática del grupo y de la comunidad se pierde entre sistema, botín y PNJ. Hoy: el menú del juego; límite: largo, y nada se crea solo al entrar a un grupo.

**P4. Alfa también llena General.** Evidencia: §6.3. Causa: una sola salida a `DEFAULT_CHAT_FRAME`, sin destino elegible. Impacto **(I)**: entre 2 y 4 líneas por misión en la misma pestaña que el grupo. Hoy: no hay ajuste para las líneas locales de misiones.

**P5. Cuadros de grupo que se confunden.** Evidencia: §9. Causa: un solo rasgo (el color de clase, apagado) para distinguir; nombre blanco; 9 clases. Impacto: en 5 personas, 72 % de los grupos tienen colores repetidos, y en 20, el 89 % de los cuadros se parecen a otro. Hoy: «vivo» y «un color» en Curación, que no conoce; límite: tampoco resuelven el palomar.

**P6. Dos ajustes para lo mismo en el recuadro; uno muerto en su estado.** Evidencia: §7.4. Causa: «Modo compacto» del motor y «Mostrar más» de Rutas, que conviven desde la 1.1.0. Impacto: un control del recuadro que no hace nada.

**P7. Lo de la 1.7.7 no se podrá medir.** Evidencia: §4 (`Uso.lua:159-165`; `Entrada.lua`; `Rastreador.lua:2180`). Impacto: sin base y sin comprobación después de publicar.

**P8. Las bases son viejas.** Evidencia: §2 (1.7.3 y 1.7.4 sin entradas; 1.7.5, 1 min; 1.7.6 sin jugar). Impacto: se diseñaría sobre el territorio de la 1.7.2.

**P9. Avisos de Comercio que se repiten.** Evidencia: §12. Causa: una tarjeta por visita, y en 45 min hubo 5 visitas. Impacto: pidió callar Comercio y Ruta. (Es de «comunicación de Alfa», no del chat social.)

---

## 16. Candidatos (solo lo que no está hecho; revisado en el código)

### K1. Los botones del recuadro se van con él — S, riesgo medio
- **Para el jugador:** cierras el recuadro de tu guía y se va todo lo suyo: el ícono del objeto que empieza misión y los demás botones. Lo abres y vuelven a su fila.
- **H:** §8 (cerró con la «×» el 12/12 20:56; `ui.shown = false`; 4 pendientes; `Botones.lua:30-31, 912`; `Rastreador.lua:1983-1988, 2511-2514`).
- **I:** el diseño de la 1.7.0 supuso que sin recuadro los querías sueltos. Para él, cerrar el recuadro es «quítame la guía de enfrente».
- **KPI:** B1 (hoy hasta 4 → 0). Vuelven en ≤ 1 cuadro al abrirlo; si lo cierra en pelea, se van al terminar.
- **Archivos:** `src/Alfa_Comodidades/Botones.lua` (`visible`, `Bt.Acoplar`), `src/Alfa_Rutas/Rastreador.lua` (`desacoplar`, `OnHide`), `motor/Alfa/UI/Interfaz.lua` (`ui.shown`), Ajustes (opción «Dejar los botones aunque cierre la guía», apagada).
- **Mapa ≠ territorio:** el banco prueba los botones con el recuadro a la vista; en su juego el recuadro estaba cerrado y el botón seguía (§8).
- **Primeros principios:** el jugador ve una sola cosa, «la guía». Lo que vive dentro de ella comparte su visibilidad (y su opacidad), no solo el lugar.
- **Segundo orden:** quien usaba los botones con la guía cerrada los pierde (por eso la opción). En mazmorra el recuadro se esconde solo (`ui.instance = "hide"`) y ahí se usan objetos de misión: decidir si ese caso también los esconde (**propuesta:** solo con un cierre tuyo).
- **Inversión:** fallaría si se intenta esconder un botón seguro en pelea (bloqueado; `N.FueraDeCombate`), si queda con opacidad 0 pero clicable (atrapa clics), o si el caso `ui.combat = "hide"` deja de funcionar (ahí se usan).
- **Círculo de competencia:** dentro, es código propio con patrones que ya existen (`FueraDeCombate`, `Acoplar(nil)`). Fuera, cómo se comporta un botón seguro escondido en una pantalla de carga de Forever: probar en el juego.

### K2. «Para después» en el objeto que empieza misión — S, riesgo bajo
- **Para el jugador:** si no quieres esa misión ahora, clic derecho en el botón y «Para después». Deja de brillar y vuelve solo cuando llegue otro.
- **H:** `Empieza.lua:89-132` (solo `Revisar/Actual/Usado`); brillo en bucle (`Botones.lua:713-730`); 4 pendientes (personaje `Alfa.lua:162-171`).
- **I:** un objeto de una misión lejana ocupa el botón y late sin fin; por eso estorba más todavía con el recuadro cerrado.
- **KPI:** B2 (0 → 1 clic); el brillo se calma a los 10 s de verlo.
- **Archivos:** `src/Alfa_Comodidades/Empieza.lua` (estado `despues` por personaje, que se poda igual que `seen`), `Botones.lua` (menú y brillo), textos (7 idiomas).
- **Mapa ≠ territorio:** el plan de la 1.5.0 supuso que «lo tocas o lo aceptas». En su juego, 4 esperaban a la vez.
- **Primeros principios:** un aviso que no se puede contestar es ruido.
- **Segundo orden:** si después esa misión entra en la guía, el paso la vuelve a pedir: lo del paso va primero (`Botones.lua:914-918`).
- **Inversión:** que el clic derecho use el objeto (atributos del botón seguro, `RegisterForClicks("AnyUp", "AnyDown")`, `Botones.lua:512`); que el menú se abra en pelea.
- **Círculo de competencia:** dentro (estado propio). Fuera: cómo responde el botón seguro al clic derecho en Forever.

### K3. Pestañas a tu manera, con plantillas — M (L con deshacer y todos los casos), riesgo medio
- **Para el jugador:** en «Tu chat», «Crear pestaña» → Grupo, Hermandad, Comunidad, Susurros, Comercio, Alfa o a tu gusto. Sale solo con lo suyo y, si quieres, deja de salir en General. Con deshacer.
- **H:** §6.1 (2 pestañas; 48 tipos en General; «Clan» y «Hermandad» abandonadas); §6.2 (la ventana nueva del juego trae 8 tipos revueltos; tope de 10; quedan 7); §6.3 (Alfa no crea pestañas).
- **I:** intentó hacerlo con el menú del juego y lo dejó: la pestaña nueva sale revuelta y arreglarla son unos 12 pasos.
- **KPI:** B3, B5, B6 (≈12 pasos → ≤ 2 clics); ningún tipo de mensaje queda sin pestaña.
- **Archivos:** nuevo `src/Alfa_Comodidades/Pestanas.lua` (o junto a `Charla.lua`), `Chat.lua` (vestir la nueva ya funciona por el gancho de `:275`), `Pagina.lua` («Tu chat»), textos; prueba del banco con las 10 ventanas.
- **Mapa ≠ territorio:** «el jugador sabe hacer pestañas» es el mapa; en su juego hay dos abandonadas.
- **Primeros principios:** una pestaña es un filtro con nombre: qué tipos y qué canales. Lo demás es presentación.
- **Segundo orden:** sacar un tipo de General puede esconderlo si luego se cierra la pestaña nueva (`FCF_Close` borra sus tipos, `:1795-1796`): al cerrarla hay que devolverlo a General. Las ventanas son del personaje (`chat-cache.txt`): la plantilla puede guardarse por cuenta y aplicarse en cada personaje con su permiso.
- **Inversión:** fallaría si contamina la caja de escribir (el juego corre `ClearHistory`/`SetLastActiveWindow` al crear, `:744-754`, y `Chat.lua:22-25` advierte por los `/cast`), si se pasa de 10 ventanas, o si cambia lo que el jugador ya tenía sin preguntar.
- **Círculo de competencia:** fuera. La UI del chat es del juego y Alfa nunca la ha manejado. Prototipo pequeño, prueba de `/cast` desde la pestaña nueva en el juego antes de crecer.

### K4. Pestaña «Grupo» que aparece sola al entrar a un grupo — S sobre K3, riesgo medio
- **Para el jugador:** entras a un grupo y aparece «Grupo» con lo del grupo y la instancia; sales y se esconde (lo dicho queda guardado hasta el siguiente grupo).
- **H:** grupo casi cada día de juego, con 10 compañeros el 11/12 y el 12/12 (§10); hoy el grupo cae en General con 47 tipos más (§6.1).
- **I:** en grupos de desconocidos, lo del grupo es lo que más importa leer y lo que más se pierde.
- **KPI:** B7 (no existe → ≤ 2 s fuera de pelea).
- **Archivos:** los de K3, más los eventos de grupo (`GROUP_ROSTER_UPDATE`) con `N.FueraDeCombate`.
- **Mapa ≠ territorio:** sus grupos son de 5 como mucho y sin banda: la plantilla es grupo + instancia; banda, opcional.
- **Primeros principios:** si ya sabes que vas a querer leer al grupo, que la pestaña exista cuando hay grupo y no estorbe cuando no.
- **Segundo orden:** se preguntaría una sola vez («¿Te armo una pestaña de grupo cuando entres a uno?»); nunca se manda nada al chat (regla 3).
- **Inversión:** que se cree y destruya en cada invitación (usar una ranura fija y esconderla); que entrar a un grupo en pelea haga trabajo pesado.
- **Círculo de competencia:** igual que K3.

### K5. Las líneas de Alfa van a donde elijas — S, riesgo bajo
- **Para el jugador:** lo que Alfa dice de tus misiones puede ir a una pestaña «Alfa» (o a la que elijas) en lugar de General. Si no eliges, todo queda como hoy.
- **H:** §6.3 (`Varios.lua:20-24`; `PartyChat.lua:203-216`; 509 llamadas a `N.Imprimir`).
- **I:** parte de lo «rebujado» es Alfa misma.
- **KPI:** B8 (100 % → 0 % si eligió); una sola salida con destino, en vez de 3 más las menciones directas.
- **Archivos:** `motor/Alfa/Base/Varios.lua`, `motor/Alfa/Quests/PartyChat.lua`, los 9 archivos con `DEFAULT_CHAT_FRAME`.
- **Mapa ≠ territorio:** cada aviso de Alfa se piensa solo; en su chat se suman al grupo, al botín y al sistema.
- **Primeros principios:** un mensaje vale si llega a donde lo miras.
- **Segundo orden:** si la pestaña de Alfa no se mira, se pierden avisos importantes. Lo importante ya va por aviso o por el recuadro; el chat queda como registro.
- **Inversión:** respuestas a `/alfa` que se van a otra pestaña y parece que no pasó nada: esas siguen en la ventana donde escribiste.
- **Círculo de competencia:** dentro (código propio, un solo punto de salida).

### K6. Cuadros de grupo que se distinguen sin depender del color — M, riesgo medio
- **Para el jugador:** cada compañero se reconoce de un vistazo, aunque haya tres de la misma clase: su número de lugar, su nombre del color de su clase y un borde propio. Con 5 o con 40.
- **H:** §9 (11,5 de mínimo; 36 % / 89 %; nombre blanco; 9 clases); Curación de fábrica y sin abrir (§4, §7.2).
- **I:** «se ven parecidos» = color apagado, la misma clase con el mismo color y el nombre igual en todos.
- **KPI:** B9 (36 % en 5 y 89 % en 20 → 0 % sin otro rasgo); B10 (≥ 20 o rasgo por lugar); sin subir B13.
- **Archivos:** `src/Alfa_Curacion/Color.lua`, `Marcos.lua`, `Pagina.lua`, `Tamanos.lua`; foto del banco con 5/10/20/40 y clases repetidas; `prueba_letras` (que nada se corte en 84×32).
- **Mapa ≠ territorio:** el color de clase funciona en las capturas con 5 clases distintas; en su territorio, el 72 % de los grupos de 5 repite clase.
- **Primeros principios:** distinguir pide un rasgo único por persona. 9 colores de clase no alcanzan para 10 o más personas.
- **Segundo orden:** más texturas por cuadro, por 40 cuadros: medir el costo. En mazmorras los nombres y la clase pueden ser secretos: el número de lugar no depende de eso.
- **Inversión:** fallaría si se vuelve un arcoíris que tapa lo importante (vida, perjuicios), si los textos se cortan, o si el color por persona choca con «color por perjuicio» (`K.ColorPerjuicio`, `nucleo.daltonico`).
- **Círculo de competencia:** dentro (Curación es propia y tiene banco); fuera, cómo se ve en su monitor: captura suya.

### K7. Un solo control de cuánto muestra el recuadro — S, riesgo bajo
- **Para el jugador:** «Mostrar más / menos» siempre hace lo que dice, desde el menú del recuadro o desde Ajustes.
- **H:** §7.4.
- **KPI:** B11 (2 → 1; 1 muerto → 0).
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua`, `src/Alfa_Rutas/Pagina.lua`, `motor/Alfa/UI/Options.lua`; migración 15 (`ui.compact = true` → `seguimientoCompleto = false`, y se quita `ui.compact`); `tools/indice_ajustes.py`; `fabrica.json`.
- **Mapa ≠ territorio:** cada ajuste funciona solo; juntos, en su cuenta, uno anula al otro.
- **Primeros principios:** una pregunta, un control.
- **Segundo orden:** quien tenía «Modo compacto» lo sigue viendo compacto; el modo foco de Lya sigue mandando (`Rastreador.lua:249`).
- **Inversión:** perder la preferencia en la migración, o dejar la clave vieja sin lector (`tools/ajustes_vivos.py` lo marcaría).
- **Círculo de competencia:** dentro.

### K8. Medir lo que la 1.7.7 promete (solo cuentas, en su computadora) — S, riesgo bajo
- **Para el jugador:** nada visible. Sirve para saber si lo nuevo de verdad se usa y funciona.
- **H:** §4 (`Uso.lua:159-165`; `Entrada.lua:89-95`; el recuadro no está en `K.VENTANAS`).
- **KPI:** B15. De 5 cosas que la 1.7.7 querrá comprobar (cierres del recuadro, botones fuera del recuadro, clics en botones del paso, pestañas creadas y usadas, líneas de Alfa por pestaña), hoy se mide 0 → 5, leíbles con `tools/leer_juego.py`.
- **Archivos:** `src/Alfa_Nucleo/Uso.lua`, `Rastreador.lua`, `Botones.lua`, el módulo de pestañas, `tools/leer_juego.py`.
- **Mapa ≠ territorio:** sin esto, la 1.7.7 se juzga con el banco.
- **Primeros principios:** lo que no se mide no se puede dar por bueno.
- **Segundo orden:** lo guardado crece poco (hoy 620 KB; medidas 16 KB). Solo números y nombres de botón: nada de textos ni de otras personas.
- **Inversión:** contar dentro de un `OnUpdate` o en pelea con trabajo pesado; guardar textos del chat (privacidad).
- **Círculo de competencia:** dentro.

### K9. Una tarjeta del comerciante por rato, no por visita — S, riesgo bajo (fuera del foco social)
- **Para el jugador:** si entras y sales del comerciante varias veces, la tarjeta «Lo que llevas vale…» sale una vez y no te persigue.
- **H:** §12 (5 en 45 min; pidió callar Comercio).
- **KPI:** B16 (5 en 45 min → ≤ 1 cada 15 min, salvo que lo que llevas cambie mucho).
- **Archivos:** `src/Alfa_Comercio/AlVender.lua` (`Av.Visita`, `N.AlLibre`).
- **Mapa ≠ territorio:** «una por visita» suponía visitas espaciadas; en su juego fueron 5 seguidas.
- **Primeros principios:** el mismo consejo dicho dos veces ya no informa.
- **Segundo orden:** si de verdad cambió lo que llevas (un botín grande), sí debe salir.
- **Inversión:** callar la tarjeta justo cuando tiene algo nuevo.
- **Círculo de competencia:** dentro.

---

## 17. Opciones para las dos decisiones grandes

**Pestañas (K3/K4)**
1. **Plantillas con las ventanas del juego** (crear sin tipos por omisión y poner solo los de la plantilla). Pros: la pestaña es del juego, se guarda sola, el jugador la ajusta con el menú de siempre y Alfa ya la viste. Contras: toca ventanas del juego; tope de 10; hay que cuidar General. Riesgo medio. Prueba: banco (10 ventanas, deshacer, ningún tipo huérfano) + `/cast` desde la pestaña nueva en el juego. **Recomendada.**
2. **Una ventana propia de Alfa** que copia mensajes por filtro. Pros: no toca el chat del juego. Contras: duplica el chat, no se escribe igual, más memoria, va contra «menos es más». Riesgo alto.
3. **Solo guiar** (abrir la configuración del juego y explicar). Pros: cero riesgo. Contras: no cumple el pedido (siguen ≈12 pasos y nada automático).

**Cuadros (K6)**
1. **Rasgo por lugar** (número o letra pequeña) + **nombre del color de su clase** + barra un escalón más viva en grupo. Pros: funciona con 5 o con 40 y con clase secreta. Contras: un texto más por cuadro. **Recomendada.**
2. **Color por persona** (paleta de 20 tonos repartida por lugar; la clase como franja). Pros: todos distintos a simple vista. Contras: se pierde «color = clase», que también informa; choca con los colores de perjuicio.
3. **Solo subir la intensidad** («vivo» de fábrica en grupo). Pros: trivial. Contras: el mínimo sube de 11,5 a 14,0; no resuelve el palomar.

---

## 18. Pruebas

| Qué | Dónde | Cómo |
|---|---|---|
| Base real de la 1.7.6 | juego | que Toxic juegue una sesión con grupo, salga (o `/reload`) y se vuelva a correr `leer_juego.py --detalle` |
| Botones con el recuadro cerrado | banco | con `ui.shown = false` fuera de pelea, los 4 tipos escondidos; en pelea, se esconden al terminar; con `ui.combat = "hide"` se quedan; debe fallar con HEAD (`tools/falla_antes.py`) |
| Botones con el recuadro cerrado | juego | cerrar con la «×» teniendo un objeto que empieza misión, dentro y fuera de pelea, y al entrar a una mazmorra |
| «Para después» | banco | el estado se guarda por personaje, se poda al salir de las bolsas y el clic derecho no usa el objeto |
| Pestañas | banco | crear «Grupo/Hermandad/Comunidad/Alfa», 10 ventanas como tope, deshacer devuelve los tipos a General, ninguno huérfano |
| Pestañas | juego | `/cast` desde la caja de la pestaña nueva sin bloqueo; `/reload` y siguen; susurros a la vista con `whisperMode` de fábrica |
| Cuadros | banco | foto con 5/10/20/40 y clases repetidas; ΔE2000 mínimo calculado; `prueba_letras` sin textos cortados; costo por cuadro con `PERFIL_MEDIR` |
| Cuadros | juego | captura de su grupo de 5 con dos de la misma clase, en su resolución |
| Un solo control | ambos | con `ui.compact = true`, «Mostrar más» del menú cambia lo que se ve; la migración conserva lo compacto |
| Medición | banco | `leer_juego.py` lee las cuentas nuevas sin textos ni nombres |

---

## 19. Dudas para Toxic

1. ¿Los «cuadritos» que se ven parecidos son los de Curación de Alfa (los que salen al entrar al grupo) o los del juego? ¿Me mandas una captura con tu grupo?
2. Cuando dices «Hermandad», ¿es la hermandad del juego (Alfa te vio sin una) o tu canal de la comunidad?
3. ¿Tú creaste las pestañas «Clan» y «Hermandad» y las cerraste porque salían revueltas?
4. Al crear una pestaña «Hermandad» o «Grupo», ¿esos mensajes salen de General o se ven en las dos?
5. La pestaña «Grupo» automática: al salir del grupo, ¿se esconde o se borra?
6. ¿Quieres que las líneas de Alfa (tus misiones) vayan a su propia pestaña?
7. Al cerrar el recuadro, ¿se van todos sus botones (objeto, apuntar, piedra, raro) o solo el del objeto? ¿Y cuando el recuadro se esconde solo al entrar a una mazmorra?
8. ¿Usas el botón para empezar misiones o las tomas de las bolsas? ¿Te sirve un «Para después»?
9. «Modo compacto» y «Mostrar más» se pisan. ¿Con cuál te quedas?
10. ¿Ya estás jugando la 1.7.6? Cuando salgas del juego (o con `/reload`) leo tus datos nuevos para tener la base real.

## 20. Supuestos y restricciones

**Supuestos**
- «Cuadritos» = cuadros de Curación de Alfa.
- «Clan» y «Hermandad» las creó él con el menú del juego.
- Los colores de clase de Forever son los de la tabla de respaldo de Alfa (los clásicos).
- La columna «¿Grupo?» de §3 sale de las horas de sus compañeros: es aproximada.
- Las CVars del chat que no están en sus archivos tienen el valor de fábrica del cliente.

**Restricciones**
- Un botón seguro no se mueve ni se esconde en pelea (`Rastreador.lua:1961-1962`; CLAUDE.md, 1.7.0).
- `SetPropagateKeyboardInput`/`MouseClicks`/`MouseMotion`/`SetPassThroughButtons` se bloquean en pelea en cualquier marco, y `pcall` no lo evita (CLAUDE.md, 1.7.0; el bloqueo viejo de §2 es de ese tipo).
- Una textura o un texto tiene una sola opacidad: `SetAlpha` y el alfa del color son la misma (CLAUDE.md, 1.7.0). Nunca opacidad 0 con el clic prendido.
- Como mucho 10 ventanas de chat; una nueva trae 8 tipos revueltos si no se pide otra cosa; cerrarla le borra tipos y canales (§6.2).
- Nada se manda solo al chat del grupo ni a canales (`docs/REGLAS-BLIZZARD.md`, regla 3; `PartyChat.lua:13-20`).
- En mazmorras y en pelea, nombres, vida y a veces clase llegan secretos (CLAUDE.md, 1.2.0; `Color.lua:29-30`).
- La caja de escribir del chat ejecuta comandos seguros: Alfa no reemplaza ni escribe en marcos del chat (`Chat.lua:22-25`).
- «Menos es más»: un solo recuadro, nada flotando, pocos mensajes (memoria de la 1.5.9 y de la 1.7.0).
- Medidas solo en su computadora y sin textos ni nombres (`N.Uso`, CLAUDE.md, 1.7.0).
