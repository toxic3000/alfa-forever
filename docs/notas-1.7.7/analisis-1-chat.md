# Análisis 1.7.7 · Área 1: pestañas del chat (pedido 2)

> Solo análisis: no se tocó el repositorio ni el juego (el juego estaba abierto: `tasklist` mostró `Wow.exe`).
> Se leyó `src/`, `motor/`, `tools/banco/`, `referencia/wow-ui-source` (commit `bebcb6b 1.60.1 (70938)`, la misma versión de Forever) y, solo para leer, el WTF del juego (sin nombres: `WTF/Account/<cuenta>/<reino>/<personaje>/`).
> Marcas: **H** = hecho con evidencia · **I** = interpretación · **S** = supuesto (se confirma en el juego).
> Las rutas de Blizzard son relativas a `referencia/wow-ui-source/Interface/AddOns/` (se leen con `git -C referencia/wow-ui-source show HEAD:Interface/AddOns/<ruta>`).

---

## 0. En corto

1. **Hoy Alfa no crea ni configura ninguna ventana de chat.** Viste las que hay, filtra mensajes y abre la caja de escribir. En `src/` y `motor/` hay 0 usos de `FCF_OpenNewWindow(`, `AddMessageGroup`, `AddChannel`, `FCF_Close` o `ResetChatWindows`. (H)
2. **El juego sí deja que un addon arme pestañas con sus propias ventanas:** `FCF_OpenNewWindow(nombre, true)` y luego `AddMessageGroup` / `AddChannel`. Caben **7 pestañas propias** (10 ventanas, 3 reservadas). Lo armado queda guardado por personaje, y al volver a entrar lo rearma el código del juego, no Alfa. (H/I)
3. **Toxic ya lo intentó a mano y no le sirvió.** En su juego existen las ventanas 4 «Clan» y 5 «Hermandad», las dos **cerradas y vacías**. Una ventana creada con «Nueva ventana» nace recibiendo 8 tipos de mensaje, como General, y dejarla «solo hermandad» cuesta unos 15 clics en la Configuración del chat. (H + I)
4. **El riesgo real es la contaminación**, no una función prohibida. Crear una pestaña escribe tablas del chat del juego con el sello de Alfa. Se controla así:
   - solo fuera de pelea;
   - nunca mientras escribes;
   - sin tocar la caja de escribir ni usar `ShowUIPanel`;
   - y con una prueba en el juego con `taintLog` antes de publicar. (I)
5. **Recomiendo UNA opción: «Tus pestañas», con las ventanas del juego.** Incluye:
   - plantillas y una pestaña a tu manera;
   - la de **Grupo automática**, con salvaguardas;
   - «Déjalo como estaba»;
   - una **marca de no leídos**, porque el juego solo hace parpadear los susurros.

   Antes hay que poner en el banco **el chat del juego tal como es**: hoy `FCF_OpenNewWindow` ahí es un comodín que devuelve `nil`.

---

## 1. El pedido y lo que entiendo

Toxic: «... que te permita crear pestañas personalizadas a tu manera ... una donde nomás esté la hermandad ... una donde esté solo lo del grupo ... si estoy en grupo, que me cree una pestaña que diga grupo en automático».

Lo que entiendo (I):
1. **Plantillas:** pestañas listas (Hermandad, Grupo...) y una **a su manera**.
2. **Grupo automático:** una pestaña **Grupo** que aparece sola cuando está en grupo.
3. **General más limpia:** hoy es «todos los chats como rebujados».

Fuera de esta área: los colores de los cuadritos del grupo (pedido 3) y el ícono del objeto que inicia misión (pedido 4).

---

## 2. (a) Lo que hace Alfa hoy con el chat

| Archivo | Qué hace | Evidencia |
|---|---|---|
| `src/Alfa_Comodidades/Chat.lua` | Viste las ventanas: fondo, pestañas, caja de escribir, letra y botones. Se engancha con `hooksecurefunc` a `FCF_OpenNewWindow`, `FCF_OpenTemporaryWindow` y `FCF_DockUpdate`, y vuelve a vestir con `N.FueraDeCombate("comodidades.chat", aplicar)`. **Regla escrita:** «No se escribe ningún campo en los marcos de Blizzard (la caja para escribir ejecuta comandos seguros como /cast)». | `Chat.lua:22-25`, `:58-70` (`marcos()`), `:271-285` (`enganchar()`) |
| `src/Alfa_Comodidades/Charla.lua` | Hora en cada línea, nombres con color de clase, copiar del chat, historial de susurros y filtro de spam. El filtro recuerda su decisión por `lineID` porque «el juego llama al filtro una vez por ventana de chat». | `Charla.lua:308`, `:490-493` |
| `src/Alfa_Comodidades/Flechas.lua` | Las flechas en la caja de escribir de `ChatFrame1..10`. | `Flechas.lua:27` |
| `src/Alfa_Comodidades/Pendientes.lua` | «Responder» abre el chat con `/w nombre ` mediante `ChatFrameUtil.OpenChat`. Lo mismo hacen otros cuatro sitios: `Alfa_Manada/Util.lua:444`, `Alfa_Manada/Buscador.lua:249`, `Alfa_Nucleo/Comandos.lua:251` y `Alfa_Enciclopedia/Fichas.lua:1503`. | `Pendientes.lua:67-76` |
| `src/Alfa_Comodidades/Conexiones.lua` | Filtro de `CHAT_MSG_SYSTEM` que agrega clase, nivel, zona y «[Invitar]». Lee hasta 1000 filas de la hermandad por llamada. | `Conexiones.lua` |
| `src/Alfa_Nucleo/Limpia.lua` y `src/Alfa_Pesca/Pesca.lua` | Ocultan y muestran `ChatFrame1..10`, las pestañas y el acoplador (pantalla limpia y pesca). | `Limpia.lua:29`, `Pesca.lua:662-676` |
| `src/Alfa_Inicio/Jugado.lua` | Calla `TIME_PLAYED_MSG` en `ChatFrame1..10`. | `Jugado.lua:41` |
| `motor/Alfa/Quests/PartyChat.lua` | Tus líneas de misiones van **siempre a General** (`DEFAULT_CHAT_FRAME`). Al chat del grupo solo van con `party.chat`. Tiene un filtro en PARTY e INSTANCE_CHAT. | `PartyChat.lua:203-206`, `:497-510` |
| `src/Alfa_Manada/Canal.lua` | El canal oculto de la Red de Alfa, filtrado para que nunca se vea. | `Canal.lua` |
| Lo que escribe Alfa | `B.Escribir` → `DEFAULT_CHAT_FRAME`. En total hay 13 usos de `DEFAULT_CHAT_FRAME` en 9 archivos. | `motor/Alfa/Base/Varios.lua:20-25` |
| Ajustes | La página **Ajustes > Ayudas automáticas** tiene tres grupos de chat: «Tu chat», «Tu gente» y «Estilo del chat». | `Pagina.lua:505`, `:68-98`, `:99+`, `:175-190` |

Valores de fábrica del chat (H, `Comodidades.lua`):
- `chat = true` (l.54)
- `chatHora = false` (l.70)
- `susurrosPendientes = true` (l.84)

Uso real (H, `tools/leer_juego.py --detalle`): en 3 días medidos, «Ajustes: Ayudas automáticas» **no aparece** entre las páginas que abre Toxic.
- I: un control que viva solo ahí casi no se encontraría.

---

## 3. (b) Cómo funcionan las ventanas de chat en este cliente

### 3.1 La variante del juego

La referencia es la misma versión que Forever: `bebcb6b 1.60.1 (70938)`. (H)

`Blizzard_ChatFrameBase/` y `Blizzard_ChatFrame/` traen carpetas `Shared/`, `Mainline/` y `Camelot/`. `Blizzard_ChatFrame.toc` (l.26-29) carga:
- `Mainline\ChatConfigFrameOverrides.lua [AllowLoadGameType mainline] [ExcludeLoadGameType camelot]`
- `[Game]\ChatConfigFrameOverrides.lua [AllowLoadGameType camelot]`
- `Mainline\ChatConfigFrame.lua [AllowLoadGameType mainline]`

⇒ Forever es **camelot, de la familia Mainline**. (H)

Camelot solo cambia el aviso de subir de nivel (`Camelot/ChatFrameOverrides.lua`, `ChatFrameUtilOverrides.lua`) y `HasPetBattleChannels` (`Blizzard_ChatFrame/Camelot/ChatConfigFrameOverrides.lua`). Todo lo de ventanas es el código Mainline. (H)

### 3.2 Límites

- **10 ventanas y 20 canales:** `Constants.ChatFrameConstants.MaxChatWindows = 10`, `MaxChatChannels = 20` (`Blizzard_APIDocumentationGenerated/ChatConstantsDocumentation.lua:214-215`). (H)
- **`NUM_CHAT_WINDOWS`** solo existe con la CVar `loadDeprecationFallbacks` (`Blizzard_DeprecatedChatInfo/Deprecated_ChatFrame.lua:4`, `:18`). Alfa ya lo cubre con `or 10` en los 6 sitios que lo usan: `Chat.lua:66`, `Charla.lua:308`, `Flechas.lua:27`, `Jugado.lua:41`, `Limpia.lua:29`, `Pesca.lua:664`. (H)
- **Reservadas:**
  - `FCF_IsChatWindowIndexReserved(i)` es `i <= C_ChatInfo.GetNumReservedChatWindows()`, y la siguiente ventana libre se busca desde «reservadas + 1» hasta 10 (`Blizzard_ChatFrameBase/Shared/FloatingChatFrame.lua:1-38`). (H)
  - En el juego de Toxic la primera ventana propia es la 4. ⇒ Reservadas = 3: General, Registro de combate y Voz. (I; se confirma con `/dump`)
  - ⇒ **7 pestañas propias como mucho** (de la 4 a la 10). (I)
- **Una ventana cerrada no ocupa lugar.** «Activa» = visible o acoplada (`Shared/FloatingChatFrame.lua:5-13`). La próxima que se cree reusa su número. (H)
- **Los susurros en ventana aparte** son ventanas temporales (`ChatFrame11` en adelante, `maxTempIndex`) y no cuentan entre las 10 (`Mainline/FloatingChatFrame.lua:881-910`). (H)
- **Ancho de las pestañas:**
  - Solo General es fija (`isStaticDocked`, `Mainline/FloatingChatFrame.lua:358`). Las demás se reparten el ancho a 60-90 px cada una, y si no caben sale el botón de «más» (`FCFDock_CalculateTabSize`, l.2439-2470). (H)
  - Con el chat de tamaño normal caben unas 3-4 pestañas además de Registro de combate. (S: depende del ancho)

### 3.3 Crear, llenar, cerrar, renombrar y restablecer

Todo en `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua`, salvo donde se dice otro archivo.

**Crear:** `FCF_OpenNewWindow(nombre, sinGruposDeFabrica)` (l.706-756). (H)
- Si no hay lugar, no devuelve nada.
- Pone nombre, color y transparencia de fábrica, limpia la ventana y le quita todo lo que recibía.
- **Sin el segundo valor, le pone 8 grupos** (l.732-741): Decir, Gritar, Hermandad, Susurro, Susurro de Battle.net, Grupo, Líder del grupo y Canales.
- La muestra, la acopla **y la deja elegida**: `FCF_DockFrame(..., true)`, l.752.
- Se queda con la caja de escribir: `ChatFrameUtil.SetLastActiveWindow`, l.754.
- Devuelve la ventana y su número.

**Llenar:** `ventana:AddMessageGroup(g)`, `RemoveMessageGroup`, `AddChannel(nombre)` y `RemoveChannel` (`Shared/ChatFrame.lua:68-78`, `:105-118`, `:149-191`). (H)
- Cambian la tabla de la ventana y registran sus eventos.
- Lo guardan en el juego con `AddChatWindowMessages` y `AddChatWindowChannel`.
- `AddMessageGroup` no revisa si el grupo ya está: hay que preguntar antes con `ContainsMessageGroup` (l.80-88).

**El camino del jugador:** «Nueva ventana» en el menú de la pestaña General. (H)
- Abre el cuadro `NAME_CHAT`.
- Ese cuadro llama `FCF_OpenNewWindow(nombre)` **sin** el segundo valor, así que la ventana nace con los 8 grupos.
- Luego `FCF_CopyChatSettings` copia color, letra y candado, no los mensajes (`Blizzard_StaticPopup_Game/GameDialogDefs.lua:1123-1158`; `FloatingChatFrame.lua:471-482`).

**El menú de la pestaña:** `FCF_Tab_SetupMenu`, l.542-640; la etiqueta del menú es **`MENU_FCF_TAB`** (l.546). (H)
- Trae Renombrar, «Nueva ventana» (solo en General y apagada si no hay lugar, l.599-607), «Configuración del chat» y Cerrar.

**Cerrar:** «Cerrar ventana» y el **clic central** llaman a `FCF_PopInWindow` (l.613-622, `:1706-1717`). (H)
- Primero devuelve a General sus mensajes y canales (`FCF_RestoreChatsToFrame`, l.1800-1819).
- Luego llama `FCF_Close`.

**`FCF_Close`** (l.1766-1798): (H)
- desacopla la ventana;
- llama `HideUIPanel(ventana)`;
- oculta la pestaña;
- y **le quita todo lo que recibía**.
- I: por eso «Clan» y «Hermandad» de Toxic quedaron vacías.

**Renombrar:** `FCF_SetWindowName` (l.993-1031) guarda el nombre con `SetChatWindowName`. (H)

**Restablecer:** `FCF_ResetChatWindows` (l.1863) borra todas las ventanas propias. **Alfa nunca debe llamarla.** (H)

**Elegir pestaña:** `FCF_SelectDockFrame(v)` (l.1678-1691). La elegida es `FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)`. Si se quita la elegida, el acoplador elige la primera (`FCFDock_RemoveChatFrame`, l.2279-2283). (H)

### 3.4 Funciones internas del juego (C) y restricciones

- **Sin documentar:** `SetChatWindowName/Shown/Docked/Locked/Color/Alpha/Size/Uninteractable`, `Add/RemoveChatWindowMessages`, `Add/RemoveChatWindowChannel`, `GetChatWindowInfo/Messages/Channels` y `ResetChatWindows`. Un `grep` en `Blizzard_APIDocumentationGenerated/` da 0 archivos. (H)
  - No se sabe si tienen restricciones. Blizzard las llama desde código sin protección, igual que lo haría un addon. (S)
- **Documentadas:**
  - `C_ChatInfo.GetNumReservedChatWindows()`, sin restricciones (`ChatInfoDocumentation.lua:275-282`).
  - `HasRestrictions` solo aparece en `PerformEmote` (l.451-453) y `SendChatMessage` (l.564-567). Esta última además lleva `RestrictedForMacroChatMessages` y `SecretArguments = "AllowedWhenUntainted"`. (H)
- **Canales:**
  - `GetChannelList()` existe: la usa la Configuración del chat (`Blizzard_ChatFrame/Mainline/ChatConfigFrame.lua:1686`, `:2258`).
  - `C_ChatInfo.IsChannelRegional` y `C_ChatInfo.GetChannelInfoFromIdentifier` se usan en la misma configuración (l.1717, l.1763). (H)

### 3.5 Dónde se guarda

- **En el disco, por personaje:** `WTF/Account/<cuenta>/<reino>/<personaje>/chat-cache.txt` (VERSION 9, 346 líneas). Por cada ventana guarda NAME, SIZE, COLOR, LOCKED, DOCKED, SHOWN, POSITION, DIMENSIONS, MESSAGES y CHANNELS. (H)
- **Al entrar, cada ventana se rearma sola** con `UPDATE_CHAT_WINDOWS` → `RegisterForMessages(GetChatWindowMessages(id))`, `RegisterForChannels(...)` y `UpdateDefaultChatTarget()` (`Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua:118-139`). (H)
- **Probablemente también en el servidor:** el comentario «UPDATE_CHAT_WINDOWS can be received before settings have been downloaded» (l.127) lo sugiere. (S)
- ⇒ Lo que arme Alfa **sigue sin Alfa**: si lo desinstalan, quedan pestañas normales del juego. Y tras un /reload lo rearma el código del juego. (I)

### 3.6 Lo que hay hoy en el juego de Toxic (chat-cache.txt, solo lectura)

| Ventana | Nombre | Estado | Recibe |
|---|---|---|---|
| 1 | General | acoplada (1), visible | **48 tipos de mensaje**: sistema, decir, gritar, susurro, grupo, banda, hermandad, oficial, PNJ, errores, botín, dinero, habilidad, canales, logros, instancia, etc. Además un canal de comunidad, y los canales de zona por máscara (l.113-178). |
| 2 | Registro de combate | acoplada (2) | abrir, oficios, mascota, experiencia, honor y varios (l.180-202) |
| 3 | Voz | ni acoplada ni visible | voz a texto (l.204-221) |
| 4 | **Clan** | **cerrada** (DOCKED 0, SHOWN 0), tamaño de letra 18 | **nada** (l.223-242) |
| 5 | **Hermandad** | **cerrada** | **nada** (l.244-260) |
| 6-10 | (sin nombre) | cerradas | nada |

- H: Toxic creó dos pestañas para su hermandad y las dos acabaron cerradas y vacías.
- I: el camino del juego no le sirvió. No sabemos por qué: ¿los 8 grupos de más, los clics, otra cosa? Va como duda para Toxic.

### 3.7 Lo que el juego no hace

- **No avisa en una pestaña escondida** cuando llega algo del grupo, la banda o la hermandad. (H)
  - `ChatTypeInfo` de PARTY, RAID, GUILD y OFFICER tiene `flashTab = false` (`Shared/ChatTypeInfoConstants.lua:5-8`).
  - Aun con `flashTab`, `ChatFrameUtil.FlashTabIfNotShown` solo hace parpadear con WHISPER y BN_WHISPER (`Shared/ChatFrameUtil.lua:1063-1073`).
  - ⇒ Si lo del grupo se **muda** de General a su pestaña, se puede perder sin darse cuenta. (I)
- **No hay plantillas ni pestaña automática de grupo.** No existe nada así en `FloatingChatFrame.lua`. (H)
- **Enter en una pestaña** escribe a ese grupo solo si la ventana recibe **exactamente un** grupo, o un solo canal (`GetDefaultChatTarget`, `Shared/ChatFrame.lua:245-265`). Se fija al entrar (`ChatFrameOverrides.lua:132`). (H)
  - Una pestaña Grupo con 7 grupos no lo tiene. (I)
- **Susurros en una pestaña por persona:** existe, con la CVar `whisperMode` en `popout` o `popout_and_inline` (`FloatingChatFrame.lua:2805-2821`, `:2847-2880`). (H)
  - Alfa no la usa: `grep whisperMode|chatStyle` en `src/` y `motor/` da 0. Toxic no la tiene puesta: `Config.wtf` no trae `whisperMode`. (H)

### 3.8 Los grupos de mensajes que importan

Todos en `Shared/ChatTypeInfoConstants.lua` (H):

| Grupo | Líneas | Eventos que trae |
|---|---|---|
| WHISPER | l.110-115 | susurro, susurro enviado, ausente y no molestar |
| PARTY | l.117-120 | grupo y PNJ del grupo |
| PARTY_LEADER, RAID, RAID_LEADER, RAID_WARNING, INSTANCE_CHAT, INSTANCE_CHAT_LEADER | l.122-144 | uno cada uno |
| GUILD | l.146-149 | hermandad y mensaje del día |
| OFFICER | l.151-153 | oficiales |
| SKILL, LOOT, MONEY, CURRENCY, OPENING, TRADESKILLS | l.222-244 | habilidad, botín, dinero, monedas, abrir y oficios |
| CHANNEL | l.258-262 | **solo** avisos de entrar o salir de canales, no los mensajes del canal |
| BN_WHISPER | l.274-277 | susurro de Battle.net |
| SYSTEM | `Mainline/ChatTypeInfoConstantsOverride.lua:4-8` | sistema, tiempo jugado, subir de nivel |
| GUILD_ACHIEVEMENT | `Mainline/ChatTypeInfoConstantsOverride.lua:14-17` | logros de la hermandad y objetos que consiguió la hermandad |

La Configuración del chat del juego tiene **18 casillas solo en su sección «Chat»** (`CHAT_CONFIG_CHAT_LEFT`, `ChatConfigFrame.lua:16-145`), más las de «Otros» (por ejemplo, «Canales» en `CHAT_CONFIG_OTHER_SYSTEM`, l.263+) y una página de canales. (H)

---

## 4. (c) Riesgos: contaminación, bloqueos y secretos

### 4.1 Lo que quedaría con el sello de Alfa al crear una pestaña (I, leyendo el código)

- **Campos de la ventana:** `isDocked`, `dock`, `messageTypeList`, `channelList`, `zoneChannelList`, el nombre...
- **El acoplador:** `GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES`, `.selected` e `.isDirty` (`FCFDock_AddChatFrame` l.2211-2233; `FCFDock_SelectWindow` l.2298-2312).
- **Globales:** `LAST_ACTIVE_CHAT_EDIT_BOX` (`ChatFrameUtil.lua:585-610`), y `SELECTED_DOCK_FRAME` si Alfa vuelve a elegir la pestaña de antes (l.1679).

Esto **rompe la regla escrita de `Chat.lua:22-25`** («No se escribe ningún campo en los marcos de Blizzard»). Es una decisión de diseño, no un detalle: va como duda.

### 4.2 Quién lee eso después

| Camino | Qué lee antes de lo seguro | Riesgo |
|---|---|---|
| `/cast` escrito en el chat | Enter → `SendText(1)` → `ParseText(1)`, que solo lee el texto antes de correr el comando seguro (`Shared/ChatFrameEditBox.lua:218-256`, `:295`, `:451`). | I: no lo debería alcanzar. **Se confirma en el juego.** |
| Macros con `/cast` | Cada línea copia el tipo de chat de **la caja de General** (`DEFAULT_CHAT_FRAME.editBox:GetChatType()`, un atributo) antes de correr (`Shared/MacroExecutionManager.lua:9-28`). | I: crear una pestaña no toca esa caja. Pero Alfa **ya** la abre con texto en 5 sitios (`OpenChat("/w nombre ")`), y eso sí puede escribir su tipo de chat con el sello de Alfa. S: sin confirmar; con la 1.7.5 hay 0 bloqueos guardados, y el único de antes es `SetPropagateKeyboardInput` (`leer_juego.py`). |
| Enviar lo que escribes | `SendChatMessage` tiene `HasRestrictions` (`ChatInfoDocumentation.lua:564-567`). | S: si el tipo de chat de la caja llevara el sello de Alfa, el envío podría salir bloqueado en el candado de mensajería. ⇒ **Alfa nunca escribe atributos de una caja de chat** (ni `chatType`, ni `tellTarget`, ni `channelTarget`). |
| Menú de la pestaña en pelea | «Configuración del chat» hace `ShowUIPanel(ChatConfigFrame)` y lee la ventana (`isDocked`). Con el sello, en pelea sale «acción bloqueada» (`Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:854-861`). | S: se confirma en el juego. Fuera de pelea no aplica. |
| Mando y mapa | Leen la ventana elegida para darle el foco o pegar el enlace del punto (`ShortcutsActionBar.lua:84-92`, `WorldMap.lua:720-737`). | I: no llaman nada protegido. |
| Después de /reload o de volver a entrar | Todo lo rearma el juego (§3.5). | I: el sello **dura solo esa sesión**. |

### 4.3 En pelea

- **`FCF_Close` termina en `HideUIPanel`.** En pelea y con el sello de Alfa, si la ventana está a la vista, **no la oculta** y sale «acción bloqueada». (H)
  - Evidencia: `UIParentPanelManager.lua:905-928`; `DisplayInterfaceActionBlockedMessage` en `Mainline/ChatFrameUtilOverrides.lua:3-12`.
  - Como `FCF_Close` ya la desacopló antes (l.1777), quedaría **flotando sin pestaña**. (I)
  - ⇒ Crear, cerrar y mudar, **solo con `N.FueraDeCombate`** (`src/Alfa_Nucleo/Nucleo.lua:918-935`).
- **El aviso de cambio de grupo puede llegar en plena pelea** (aceptas una invitación peleando): hay que esperar al fin de la pelea. (I)

### 4.4 Mientras escribes

- **Te cortaría lo que escribes.** Con el estilo de chat «im», `SetLastActiveWindow` **oculta la caja anterior** (`ChatFrameUtil.lua:590-594`). (H)
  - Si Alfa crea la pestaña Grupo justo cuando escribes en General, se corta lo que escribías. (I)
  - ⇒ Esperar a que `ChatFrameUtil.GetActiveWindow()` sea `nil` (l.511-513).
- **Te cambiaría de pestaña.** `FCF_OpenNewWindow` **elige la pestaña nueva** (l.752). (H)
  - La automática te movería sin pedirlo. ⇒ Volver a la pestaña que tenías con `FCF_SelectDockFrame`. (I)

### 4.5 Secretos

- **Los mensajes de jugadores llegan secretos durante el candado de mensajería** (`SecretInChatMessagingLockdown = true`). (H)
  - Grupo, banda, instancia, hermandad, susurro, canal y sistema: `ChatInfoDocumentation.lua:2067`, `:2231`, `:1760`, `:1623`, `:2594`, `:1172`, `:2454`.
  - Lo dice `C_ChatInfo.InChatMessagingLockdown()` (l.293-299).
  - Botín y dinero **no** son secretos (l.1816, l.1843).
- ⇒ Primeros principios: **con las ventanas del juego Alfa no lee ni un mensaje**; el juego reparte por evento. Una ventana propia de Alfa tendría que leer el texto y se quedaría muda en el candado. (I)
- **Las pestañas de susurro** tienen nombre secreto y el juego les da ancho fijo (`FCF_HasSecretName`, l.72; l.2386-2389). Las de Alfa llevan texto de Alfa, sin ese problema. (I)
- **Los filtros de Alfa** ya se saltan lo que no se puede leer (`canaccessvalue`, `Shared/ChatFrameFilters.lua:115-119`) y corren **una vez por cada ventana que recibe ese evento**. (H)
  - Una pestaña Grupo que no reciba SYSTEM no hace correr de más el filtro de Conexiones, que lee la hermandad. (I)

### 4.6 Lo que solo se confirma en el juego

La lista está en §10. Lo central (S):
- ¿Cuántas ventanas reserva Forever?
- ¿Qué estilo de chat usa (`chatStyle`)?
- ¿Bloquea algo una pestaña creada por Alfa (`taintLog`)?
- ¿Abre en pelea la Configuración desde una pestaña de Alfa?

---

## 5. Los problemas, con su fórmula

### P1 · Armar una pestaña social con el juego cuesta y nace revuelta

- **Proceso:** clic derecho en General → «Nueva ventana» → escribir el nombre → la ventana nace con 8 grupos → clic derecho → «Configuración del chat» → desmarcar y marcar en dos secciones → cerrar.
- **Síntoma:** «tengo 2 pestañas... todos los chats como rebujados».
- **Evidencia (H):**
  - las ventanas 4 «Clan» y 5 «Hermandad» están cerradas y vacías (`chat-cache.txt` l.223-260);
  - General recibe 48 tipos de mensaje (l.122-169);
  - la ventana nace con 8 grupos (`FloatingChatFrame.lua:732-741`; `GameDialogDefs.lua:1123-1158`).
- **Impacto (I):** lo que dicen la hermandad y el grupo se pierde entre botín, sistema, PNJ y canales.
- **Solución actual y su límite:** la Configuración del chat del juego. Está completa, pero son unos 15 clics, 18 casillas solo en «Chat» y no hay plantillas. Cerrar una pestaña devuelve todo a General.
- **Hipótesis de causa (I):** el juego no tiene plantillas y la ventana nueva nace como copia de General.

### P2 · No hay pestaña de grupo automática

- **Proceso:** entras en un grupo; lo del grupo cae en General junto con todo lo demás.
- **Síntoma:** «si estoy en grupo, que me cree una pestaña que diga grupo».
- **Evidencia (H):** no existe nada así en el juego; PARTY, RAID e INSTANCE_CHAT son grupos distintos (`ChatTypeInfoConstants.lua:117-144`).
- **Impacto (I):** en mazmorra o banda se pierde lo que dice el grupo.
- **Solución actual y su límite:** armarla a mano (ver P1). Además queda fija aunque juegues solo.
- **Hipótesis de causa:** el juego no lo ofrece; Alfa no toca ventanas.

### P3 · Una pestaña escondida no avisa

- **Proceso:** llega un mensaje del grupo o de la hermandad a una pestaña que no estás viendo.
- **Síntoma:** no te enteras.
- **Evidencia (H):** solo parpadean los susurros (`ChatFrameUtil.lua:1063-1073`; `ChatTypeInfoConstants.lua:5-8`).
- **Impacto (I):** si lo social se muda de General, se pierden mensajes.
- **Solución actual y su límite:** dejarlo también en General, duplicado.
- **Hipótesis de causa:** decisión del juego.

### P4 · Crear pestañas desde Alfa tiene un riesgo que el banco no ve

- **Proceso:** Alfa llama a `FCF_OpenNewWindow` y a los grupos.
- **Síntoma posible:** «acción bloqueada», una ventana flotando, lo que escribías cortado.
- **Evidencia:**
  - H: las tablas del chat quedan escritas por Alfa (§4.1); `HideUIPanel` se bloquea en pelea (`UIParentPanelManager.lua:854-861`, `:905-928`); en «im» se oculta la caja anterior (`ChatFrameUtil.lua:590-594`).
  - H: el banco no imita la contaminación (`tools/banco/LEEME.md:16`).
- **Impacto:** si se rompe `/cast` o una macro en pelea, es lo peor que le puede pasar a un jugador. (I)
- **Solución actual y su límite:** la regla de `Chat.lua:22-25` lo evitaba no haciendo nada de esto.
- **Hipótesis de causa:** la contaminación es por diseño del juego. Se mitiga, no se elimina. (I)

### P5 · El banco no tiene el chat del juego

- **Proceso:** una prueba de pestañas en el banco.
- **Síntoma:** pasaría o fallaría por el banco, no por Alfa.
- **Evidencia (H):**
  - existen `ChatFrame1..10` con pestaña, fondo y caja (`tools/banco/api.lua:683-699`), pero sin número de ventana (`GetID` da 0 si no hay `SetID`, `mock.lua`);
  - no hay `FCF_*`, ni grupos, ni `GENERAL_CHAT_DOCK`;
  - `C_ChatInfo` solo tiene 3 funciones (`api.lua:678`);
  - un global que no existe es un comodín y llamarlo devuelve `nil` (`mock.lua:50-55`; `api.lua:740-768`): `FCF_OpenNewWindow("Grupo", true)` daría `nil`, como si no hubiera lugar;
  - `hooksecurefunc` ignora lo que no es función (`api.lua:516-525`), así que hoy los ganchos de `Chat.lua` no corren en el banco.
- **Impacto:** las pruebas no protegen lo nuevo. (I)
- **Solución actual y su límite:** probar en el juego a mano. Es lento y no se repite.
- **Hipótesis de causa:** nunca se necesitó; Alfa no tocaba ventanas.

---

## 6. (d) Opciones

### Opción A · Solo guiar (la base)

Alfa explica los pasos para crear la pestaña con el juego, con Lya o un aviso, y quizá resalta la pestaña General. No toca nada.

- **Pros:**
  - cero contaminación;
  - cero código del chat.
- **Contras:**
  - no cumple el pedido («que el addon te permita crear»);
  - siguen siendo unos 15 clics;
  - no hay Grupo automático;
  - Alfa **no puede abrir la Configuración del chat**, porque es `ShowUIPanel` y está prohibido desde Alfa.
- **Riesgo:** bajo, pero falla el objetivo.
- **Prueba en el banco:** 0 llamadas a `FCF_*` y a `ShowUIPanel`.
- **Prueba en el juego:** seguir los pasos y contar los clics.

### Opción B · «Tus pestañas» con las ventanas del juego (recomendada)

**Qué hace:**
- **Plantillas:** Hermandad, Grupo, Susurros, Comercio y canales, Botín.
- **«A tu manera»:** una ventanita con un nombre y unas 9 casillas en palabras simples. También sirve para cambiar una pestaña que ya existe.
- **Grupo automático.**
- **No leídos** en las pestañas.
- **«Déjalo como estaba».**

**Cómo, siempre igual:**
- `FCF_OpenNewWindow(nombre, true)` y luego `AddMessageGroup` / `AddChannel`, preguntando antes con `ContainsMessageGroup` y `ContainsChannel`.
- Solo con `N.FueraDeCombate` y sin chat activo.
- Después vuelve a elegir la pestaña que tenías.
- Nunca `FCF_ResetChatWindows`, nunca `ShowUIPanel` y nunca atributos de la caja.

**Lo social se copia, el ruido se muda** (propuesta de fábrica):
- Grupo y Hermandad se **copian**: siguen también en General.
- Botín y Comercio se **mudan**: salen de General.
- Cada plantilla trae su casilla «Sacarlo de General».

**Pros:**
- cumple el pedido;
- sigue funcionando sin Alfa;
- no lee mensajes, así que el secreto no le afecta;
- el juego lo rearma al entrar, sin el sello de Alfa.

**Contras:**
- rompe la regla de `Chat.lua:22-25`;
- deja el sello de Alfa en esa sesión;
- necesita la prueba en el juego (§10);
- agrega código: un archivo nuevo, `Pestanas.lua`.

**Riesgo:** medio.

**Prueba en el banco:** `tools/banco/chat.lua`, el chat del juego tal como es, y `prueba_177_pestanas.lua` (§7).

**Prueba en el juego:** `taintLog` y la lista de §10.

#### B-1 · Grupo que va y viene (lo que pidió)

- **Al entrar** en un grupo, banda o grupo del buscador:
  - Alfa espera a estar fuera de pelea y a que no escribas;
  - crea «Grupo» con PARTY, PARTY_LEADER, RAID, RAID_LEADER, RAID_WARNING, INSTANCE_CHAT e INSTANCE_CHAT_LEADER;
  - y te deja en la pestaña que tenías.
- **Al salir:** se quita sola fuera de pelea, tras una gracia de unos 60 s (para no parpadear si te vuelven a invitar). Solo si sigue siendo de Alfa: mismo número, mismo nombre y acoplada.
- **Si la cierras tú:** no vuelve en ese grupo.
- **Si no hay lugar:** una sola línea, una vez por sesión.
- **Pros:** es lo pedido; no queda una pestaña vacía cuando juegas solo.
- **Contras:** más cambios en caliente (sello en cada grupo); lo que se dijo en el grupo se va con la pestaña, aunque sigue en General si se copia.
- **Riesgo:** medio.

#### B-2 · Grupo que se crea una vez y se queda

- La primera vez que estás en grupo, Alfa crea la pestaña y la deja. Después el juego la rearma solo al entrar.
- **Pros:** casi sin cambios en caliente; menos sello.
- **Contras:** pestaña vacía cuando juegas solo; no es exactamente lo pedido.
- **Riesgo:** bajo-medio.
- Es el **plan de respaldo** si la prueba con `taintLog` sale mal con B-1.

### Opción C · Una ventana de chat propia de Alfa

Un marco de Alfa que escucha los `CHAT_MSG_*` y pinta lo filtrado.

- **Pros:**
  - control total del aspecto;
  - no toca el chat del juego.
- **Contras:**
  - tiene que leer el texto, y en el candado de mensajería llega secreto (§4.5);
  - hay que rehacer enlaces, clic en nombres, historial y escribir;
  - no es una pestaña del juego;
  - mucho código, contra «menos es más».
- **Riesgo:** alto.
- **Prueba en el banco:** mensajes secretos.
- **Prueba en el juego:** una mazmorra.

### Opción D · Filtrar General con botones de Alfa

General cambia lo que recibe según el botón: Todo, Grupo, Hermandad.

- **Pros:** sin ventanas nuevas.
- **Contras:**
  - lo que General deja de recibir no se guarda: al volver a «Todo», falta;
  - el sello cae en la ventana principal, la de la caja que leen las macros;
  - es confuso.
- **Riesgo:** alto.

### Casos borde (para la opción B)

| Caso | Qué hace Alfa | Evidencia o razón |
|---|---|---|
| Banda | La pestaña Grupo ya trae RAID, RAID_LEADER y RAID_WARNING. No se renombra a «Banda»: el nombre queda guardado y cambiarlo es otro cambio en caliente. | `ChatTypeInfoConstants.lua:126-136` |
| Grupo del buscador o mazmorra | La pestaña Grupo trae INSTANCE_CHAT e INSTANCE_CHAT_LEADER. Alfa ya sabe distinguir «instancia» (`PartyChat.lua:94`, `Lya/Dia.lua:255`). | `ChatTypeInfoConstants.lua:138-144` |
| Las 10 ventanas llenas (7 propias) | `FCF_OpenNewWindow` no devuelve nada. Alfa dice una vez «No hay lugar para otra pestaña: cierra una que no uses». Nada de restablecer. | `Shared/FloatingChatFrame.lua:25-38` |
| La renombra el jugador | Alfa la sigue por su número y no le cambia el nombre (gancho en `FCF_SetWindowName`). | l.993-1031 |
| La desacopla o la mueve | Deja de ser «de Alfa» para el cierre automático: nunca cierra una ventana suelta. | `FCF_UnDockFrame`, l.1663 |
| La cierra (menú o clic central) | Gancho en `FCF_Close`: Alfa la olvida y, si es la de Grupo, no la vuelve a abrir en ese grupo. | l.613-622, `:1706-1717`, `:1766` |
| «Restablecer» del juego | Al entrar, Alfa revisa con `GetChatWindowInfo` y olvida lo que ya no existe. | l.1863 |
| General sigue mostrando lo del grupo | De fábrica, **sí** (se copia). Con «Sacarlo de General», lo muda y lo regresa a General al cerrar la pestaña. **Lo del grupo siempre llega a alguna ventana:** si la pestaña no existe, General lo tiene. | §3.7 (no parpadea) |
| Estás escribiendo | Espera a `ChatFrameUtil.GetActiveWindow() == nil`. | `ChatFrameUtil.lua:511-513`, `:590-594` |
| En pelea | `N.FueraDeCombate("comodidades.pestanas", ...)`; la clave evita duplicados. | `Nucleo.lua:918-935` |
| /reload, volver a entrar u otro personaje | Las pestañas son del personaje y el juego las rearma. Alfa guarda cuáles son suyas en `N.DatosPersonaje` (número, plantilla y nombre). | §3.5 |
| Desinstalan Alfa | Quedan como pestañas normales del juego. | §3.5 |
| El canal oculto de Alfa | Nunca entra en una pestaña de canales: se excluye por nombre. | `Alfa_Manada/Canal.lua` |
| Pantalla limpia y pesca | Ya recorren `ChatFrame1..10`: las nuevas quedan cubiertas. | `Limpia.lua:29`, `Pesca.lua:664` |
| Estilo del chat de Alfa | El gancho de `Chat.lua` a `FCF_OpenNewWindow` las viste solo. | `Chat.lua:271-285` |

### «Déjalo como estaba»

- **Deshace solo lo que hizo Alfa.** Alfa lleva un diario por personaje: «creé la 5 como Hermandad», «mudé LOOT de General». Al pulsar el botón, recorre el diario hacia atrás, fuera de pelea:
  - cierra sus pestañas con `FCF_Close`, no con `FCF_PopInWindow`, para no meter de más en General;
  - devuelve a General lo que mudó.
- **No es una «foto» de todo el chat:** una foto borraría lo que Toxic cambió a mano después.
- Reusa el texto y el patrón que ya existen: `L["Déjalo como estaba"]` y `N.DejarComoEstaba` (`Momentos.lua:1630-1687`).
- **La prueba del banco:** los grupos y canales de General son idénticos antes y después, y las ventanas del jugador quedan intactas.

### Dónde vive el control (sin ruido en el menú de Alfa)

1. **En el chat mismo:** una línea de Alfa en el clic derecho de cualquier pestaña, «Pestañas de Alfa ›», con su submenú: plantillas, «A tu manera...», «Cambiar esta pestaña...» y «Déjalo como estaba». Es `Menu.ModifyMenu("MENU_FCF_TAB", ...)` con la regla de una línea de Alfa por menú (`AlfaMenuLinea`, como `CopiarNombre.lua:68-92`). En pelea, la línea dice «después de la pelea».
2. **En Ajustes > Ayudas automáticas > Tu chat:** la fila «Pestañas del chat» con el botón «Armar», y su hija «Grupo automático». (`Pagina.lua:68-98`)
3. **En el buscador:** `O.Accion{...}` (`motor/Alfa/UI/Options.lua:2257-2262`) y el comando `/alfa pestanas`.

**Nada nuevo en el menú de Alfa.**

---

## 7. (e) El banco: qué hay y qué falta

**Lo que hay (H):**
- `ChatFrame1..10` con pestaña, fondo y caja; las 1-2 visibles (`api.lua:683-699`).
- `DEFAULT_CHAT_FRAME:AddMessage` solo cuenta líneas (`PRINTED`, l.699).
- `IsInGroup`, `IsInRaid` e `InCombatLockdown` devuelven `false` (`api.lua:46-49`); las escenas los cambian con `CON(...)` (`comun.lua:168`), como `prueba_142_social.lua:125-143`.
- Lo protegido en pelea ya se imita: `FUNCIONES_PROTEGIDAS` y `RESTRINGIDAS_EN_PELEA` anotan `ADDON_ACTION_BLOCKED` (`mock.lua:784-905`).

**Lo que falta (H):**
- `FCF_*`, `GENERAL_CHAT_DOCK`, `CHAT_FRAMES`, `ChatTypeGroup`, los métodos de grupo y canal, `C_ChatInfo.GetNumReservedChatWindows`, `Constants.ChatFrameConstants` y `GetCVar("chatStyle")`.
- Un almacén «del juego» que se guarde y se rearme al entrar.
- El reparto de mensajes por ventana.
- La contaminación: no se imita, y así lo dice `LEEME.md:16`.

**Qué agregar** (un archivo nuevo, `tools/banco/chat.lua`, cargado por las escenas que lo pidan; que imite al juego, no un comodín):

1. **Almacén del juego** por número de ventana: nombre, visible, acoplada (con lugar), candado, grupos y canales.
   - Con las funciones del juego: `SetChatWindowName/Shown/Docked/Locked`, `Add/RemoveChatWindowMessages`, `Add/RemoveChatWindowChannel` y `GetChatWindowInfo/Messages/Channels`.
   - Que **sobreviva a `BANCO_RECARGA=2`** y rearme las ventanas al entrar, como `UPDATE_CHAT_WINDOWS`.
2. **`ChatFrame1..10` con `SetID(i)`** y los métodos del juego: `AddMessageGroup` (sin revisar duplicados, como el juego), `RemoveMessageGroup`, `RemoveAllMessageGroups`, `ContainsMessageGroup`, `AddChannel`, `RemoveChannel`, `RemoveAllChannels`, `ContainsChannel`, `ReceiveAllPrivateMessages`, `Clear`, y `AddMessage` con su lista de líneas **por ventana**.
3. **`ChatTypeGroup`** de los grupos de §3.8.
4. **`ENTREGAR_CHAT(evento, texto, autor)`:**
   - entrega a cada ventana registrada para ese evento;
   - corre **cada filtro una vez por ventana**, como el juego;
   - con texto secreto (`SECRETO(...)` del banco) si la escena lo pide.
5. **Las `FCF_*` como en el juego:**
   - `FCF_GetNextOpenChatWindowIndex` y `FCF_CanOpenNewWindow`, con 3 reservadas que se pueden cambiar;
   - `FCF_OpenNewWindow(nombre, sinGrupos)`, con los 8 grupos de fábrica, **eligiendo la nueva** y con `SetLastActiveWindow`, que **en «im» oculta la caja anterior**;
   - `FCF_SetWindowName`, `FCF_DockFrame`, `FCF_UnDockFrame`, `FCF_SelectDockFrame`, `FCFDock_GetSelectedWindow` y `FCFDock_GetChatFrames`;
   - `FCF_PopInWindow` con `FCF_RestoreChatsToFrame`;
   - `FCF_Close` con un `HideUIPanel` que, en pelea, llamado por Alfa y con la ventana a la vista, **anota `ADDON_ACTION_BLOCKED` y no la oculta** (como `UIParentPanelManager.lua:854-928`);
   - `FCF_ResetChatWindows`, que anota si alguien la llama;
   - el clic central de la pestaña.
6. **El menú `MENU_FCF_TAB`**, para probar la línea de Alfa.
7. **`ACTIVE_CHAT_EDIT_BOX` y `ChatFrameUtil.GetActiveWindow`**, para la escena «estás escribiendo».

Con eso, `tools/banco/prueba_177_pestanas.lua` **falla con la 1.7.6**, porque no hay pestañas, y pasa con la nueva. También caza los errores típicos de una versión ingenua:
- que robe la pestaña;
- que corte lo que escribes;
- que la cree en pelea;
- que cierre una ventana del jugador;
- que deje lo del grupo sin ventana.

Esto se revisa con `tools/falla_antes.py`.

---

## 8. (f) Recomendación

**Opción B, en este orden:**
1. **El chat del juego en el banco** (CH8).
2. **Plantillas, «A tu manera» y «Déjalo como estaba», solo a pedido** (CH1, CH2, CH5). Entran por el clic derecho de la pestaña y por Ajustes.
3. **Toxic juega con `taintLog`** y la lista de §10. Esto es una **puerta**: si algo sale con el sello de Alfa en `/cast`, en una macro o en el envío, se para.
4. **Grupo automático** (CH3). B-1 si la puerta sale bien; B-2 si sale dudosa.
5. **No leídos** (CH4).

Lo social se **copia** de fábrica y el ruido (botín, comercio) se **muda**, con la casilla para cambiarlo.
CH6 y CH7 son baratos y se pueden sumar si caben.
**La opción C se descarta** (secretos y código); **la D también** (pierde historial y toca la ventana principal).

---

## 9. Candidatos (ninguno existe hoy: revisado en el código)

| Id | Título | Esfuerzo | Riesgo | KPI (base → meta) |
|---|---|---|---|---|
| CH1 | Pestañas listas con un clic (plantillas) | M | medio | clics para tener una pestaña solo de hermandad: ~15 + escribir → ≤ 3 sin escribir |
| CH2 | Una pestaña a tu manera | M | medio | casillas para armarla: 18 solo en «Chat» del juego (+ «Otros» y canales) → ≤ 10 en una vista |
| CH3 | Pestaña Grupo sola al estar en grupo | M | medio | entradas a grupo con la pestaña lista en ≤ 2 s (fuera de pelea y sin escribir): 0 % → 100 %; bloqueos 0 |
| CH4 | Saber que te escribieron en otra pestaña | S | bajo | mensajes de grupo u hermandad a una pestaña escondida sin señal: 100 % → 0 % |
| CH5 | «Déjalo como estaba» para el chat | S | bajo | volver al chat de antes: a mano, pestaña por pestaña → 1 clic, General idéntico |
| CH6 | Tus líneas de misiones en su pestaña | S | bajo | líneas de Alfa en General jugando en grupo: todas → 0 si elegiste otra pestaña |
| CH7 | Susurros: una pestaña por persona (la opción del juego) | S | bajo | pasos para tenerlos aparte: saber que existe + menú del juego → 1 casilla |
| CH8 | El chat del juego en el banco | M | bajo | casos de chat que fallan con la 1.7.6 y pasan con la nueva: 0 → ≥ 12 |

### CH1 · Pestañas listas con un clic

- **Para el jugador:** clic derecho en cualquier pestaña › Pestañas de Alfa › Hermandad (o Grupo, Susurros, Comercio y canales, Botín). Aparece la pestaña con solo eso.
- **H:**
  - la ventana del juego nace con 8 grupos (`FloatingChatFrame.lua:732-741`, por `GameDialogDefs.lua:1123-1158`);
  - en el juego de Toxic, «Clan» y «Hermandad» están cerradas y vacías (`chat-cache.txt` l.223-260);
  - General recibe 48 tipos de mensaje.
- **I:** el camino del juego cansa; por eso General quedó revuelto.
- **KPI:** clics para tener una pestaña solo de hermandad: ~15 + escribir el nombre (contado en el código, no en pantalla) → ≤ 3, sin escribir.
  - Segundo KPI: pestañas sociales vivas a los 3 días (`chat-cache.txt` y `N.Uso`): 0 → ≥ 1.
- **Archivos:**
  - nuevo `src/Alfa_Comodidades/Pestanas.lua`, con su línea en el `.toc` de Alfa_Comodidades;
  - `Pagina.lua`, fila «Pestañas del chat» en «Tu chat»;
  - `Comodidades.lua`, valores de fábrica;
  - `Textos.lua` y `textos/<loc>/*.json`;
  - `motor/Alfa/UI/IndiceFilas.lua`, regenerado con `tools/indice_ajustes.py`;
  - el menú con `Menu.ModifyMenu("MENU_FCF_TAB")`.
- **Mapa ≠ territorio:** el banco no ve la contaminación (`LEEME.md:16`); manda la prueba con `taintLog` en el juego.
- **Primeros principios:** una pestaña es nombre + lugar en el acoplador + grupos + canales, guardados por el juego. Alfa solo pone eso una vez y no lee mensajes.
- **Segundo orden:**
  - con más de 3-4 pestañas el ancho baja a 60 px y sale el botón «más» (l.2439-2470);
  - en modo copia, lo del grupo sale dos veces (General y Grupo).
- **Inversión:** fallaría si:
  - la crea en pelea (`HideUIPanel`);
  - te cambia de pestaña o te corta lo que escribes;
  - mete el canal oculto;
  - o llama a `FCF_ResetChatWindows`.
- **Círculo de competencia:** leímos el código del chat de esta versión, pero Alfa nunca ha creado ventanas ni medido su sello en Forever.

### CH2 · Una pestaña a tu manera

- **Para el jugador:** una ventanita con el nombre y unas 9 casillas en palabras simples:
  - Hermandad;
  - Grupo, banda e instancia;
  - Susurros;
  - Decir y gritar;
  - Comercio y canales (uno por uno);
  - Botín y dinero;
  - Experiencia y reputación;
  - Avisos del sistema;
  - Logros.

  Además «Sacarlo de General» y «Cambiar esta pestaña».
- **H:** la Configuración del juego tiene 18 casillas solo en «Chat» (`ChatConfigFrame.lua:16-145`), más «Otros» (l.263+) y una página de canales (l.2258), sin plantillas.
- **KPI:** casillas que hay que revisar: 18+ → ≤ 10, en una sola vista.
- **Archivos:** `Pestanas.lua` (ventanita con `K.Casillas`) y `Pagina.lua`.
- **Mapa ≠ territorio:** los nombres de canal cambian por idioma y por ciudad; se leen con `GetChannelList()` y no se escriben a mano.
- **Primeros principios:** cada casilla es uno o varios grupos de `ChatTypeGroup`; nada más.
- **Segundo orden:** si dejas una pestaña sin nada, no recibe nada. La ventanita no deja guardar sin al menos una casilla.
- **Inversión:** fallaría si edita una pestaña del jugador sin que él la elija. Solo se cambia la que él abrió desde su clic derecho.
- **Círculo de competencia:** la ventanita es de Alfa (Kit); lo nuevo es el chat (ver CH1).

### CH3 · Pestaña Grupo sola al estar en grupo

- **Para el jugador:** al entrar en un grupo, banda o mazmorra del buscador aparece «Grupo».
  - No te cambia de pestaña ni corta lo que escribes.
  - Al salir se quita sola.
  - Si la cierras, no vuelve en ese grupo.
- **H:**
  - no existe en el juego;
  - `FCF_OpenNewWindow` elige la nueva y toma la caja (l.752-754);
  - en «im» oculta la caja anterior (`ChatFrameUtil.lua:590-594`);
  - `HideUIPanel` se bloquea en pelea (`UIParentPanelManager.lua:854-861`).
- **KPI:** entradas a grupo con la pestaña lista en ≤ 2 s (fuera de pelea y sin escribir) o al terminar la pelea: 0 % → 100 %. «Acción bloqueada» y errores del chat en `/alfa errores`: 0.
- **Archivos:** `Pestanas.lua` (`GROUP_ROSTER_UPDATE`, `N.FueraDeCombate`, `N.DatosPersonaje`) y `Pagina.lua` (la hija «Grupo automático»).
- **Mapa ≠ territorio:** en el banco el grupo es un `IsInGroup` cambiado; en el juego, el aviso puede llegar varias veces y en pelea.
- **Primeros principios:** lo único que cambia al entrar en grupo es qué grupos de mensajes importan; la pestaña solo filtra.
- **Segundo orden:**
  - lo que se dijo en el grupo se va con la pestaña al cerrarla (en modo copia sigue en General);
  - si lo del grupo se mudó de General y la pestaña no existe, no llegaría a ninguna ventana. Por eso hay una regla fija: **lo del grupo siempre llega a alguna ventana**.
- **Inversión:** fallaría si:
  - pelea con el jugador (reabre lo que él cerró);
  - corre en pelea;
  - o cierra una pestaña que él renombró o desacopló.
- **Círculo de competencia:** no sabemos cuánto sello deja crear y cerrar en caliente. La puerta del `taintLog` decide entre B-1 y B-2.

### CH4 · Saber que te escribieron en otra pestaña

- **Para el jugador:** un puntito con número en la pestaña (Grupo, Hermandad, y General si está escondida) cuando llega algo y no la estás viendo. Se borra al abrirla.
- **H:** solo parpadean los susurros (`ChatFrameUtil.lua:1063-1073`; `flashTab = false` para PARTY, RAID, GUILD y OFFICER en `ChatTypeInfoConstants.lua:5-8`).
- **KPI:** mensajes de grupo u hermandad a una pestaña escondida sin señal: 100 % → 0 %.
- **Archivos:** `Pestanas.lua` (dibujo propio de Alfa sobre la pestaña) y `Chat.lua` (que el estilo lo respete).
- **Mapa ≠ territorio:** en el banco se puede contar por ventana con `ENTREGAR_CHAT`; en el juego hay que ver que el puntito no tape el texto de la pestaña.
- **Primeros principios:** basta contar eventos que esa ventana recibe (`IsEventRegistered`), sin leer el texto.
- **Segundo orden:** un puntito más en pantalla. Solo en las pestañas que no ves, y se apaga solo.
- **Inversión:** fallaría si:
  - lee el texto (secreto en el candado);
  - reemplaza `AddMessage`;
  - o atrapa clics de la pestaña (`K.SinRaton`).
- **Círculo de competencia:** dibujar sobre marcos del juego sin tomar el ratón ya lo hace Alfa (`Chat.lua`, 1.4.1).

### CH5 · «Déjalo como estaba» para el chat

- **Para el jugador:** un botón deshace solo lo que hizo Alfa: cierra sus pestañas y regresa a General lo que mudó. Tus pestañas no se tocan.
- **H:**
  - cerrar con el juego devuelve todo a General y deja la ventana vacía (l.1749-1798, l.1800-1819);
  - no hay deshacer fino;
  - el patrón ya existe (`N.DejarComoEstaba`, `Momentos.lua:1630-1687`).
- **KPI:** volver al chat de antes: a mano, pestaña por pestaña y casilla por casilla → 1 clic. En la prueba del banco, los grupos y canales de General quedan idénticos antes y después.
- **Archivos:** `Pestanas.lua` (diario por personaje) y `Pagina.lua`.
- **Mapa ≠ territorio:** el diario de Alfa puede no coincidir con lo que hay si el jugador usó «Restablecer». Al entrar se compara con `GetChatWindowInfo` y se olvida lo que no existe.
- **Primeros principios:** deshacer = recorrer hacia atrás lo que hizo Alfa, no restaurar una foto de todo.
- **Segundo orden:** si el jugador cambió General a mano después, eso se respeta.
- **Inversión:** fallaría si usa `FCF_PopInWindow` (mete de más en General) o si corre en pelea.
- **Círculo de competencia:** patrón conocido en Alfa.

### CH6 · Tus líneas de misiones en su pestaña

- **Para el jugador:** lo que Alfa te cuenta de tus misiones sale en la pestaña Grupo (o Botín) si la tienes, y General queda para platicar.
- **H:** hoy va siempre a `DEFAULT_CHAT_FRAME` (`PartyChat.lua:203-206`; `B.Escribir` en `Varios.lua:20-25`).
- **KPI:** líneas de Alfa en General por hora de juego en grupo: todas → 0 si elegiste otra pestaña.
- **Archivos:** `motor/Alfa/Quests/PartyChat.lua` (solo `aTuChat`) y `Pestanas.lua` (`AlfaPestanas.Para("misiones")`).
- **Mapa ≠ territorio:** coordinar con el área 4 (seguir misiones), que quita la voz doble de «lista para entregar» (`analisis-4-seguir-misiones.md`, P6). Esto solo cambia a dónde va lo que quede.
- **Primeros principios:** el destino de una línea propia es un parámetro, no una regla.
- **Segundo orden:** quien busque la línea en General no la verá. Por eso se elige y no viene así de fábrica.
- **Inversión:** fallaría si manda ahí las respuestas a `/alfa ...` (esas van donde escribiste).
- **Círculo de competencia:** código propio, poco riesgo.

### CH7 · Susurros: una pestaña por persona (la opción del juego)

- **Para el jugador:** una casilla «Cada susurro en su pestaña» en Tu chat. Usa la opción del juego y, al apagarla, vuelve como la tenías.
- **H:** la opción existe (`whisperMode`, `FloatingChatFrame.lua:2805-2821`, `:2847-2880`), Alfa no la usa y Toxic no la tiene puesta.
- **KPI:** pasos para tener los susurros aparte: saber que existe + el menú del juego → 1 casilla.
- **Archivos:** `Charla.lua` o `Pestanas.lua`, y `Pagina.lua`.
- **Mapa ≠ territorio:** las pestañas de susurro tienen nombre secreto. Las arma el juego, no Alfa.
- **Primeros principios:** es una CVar del juego. Alfa solo la pone en palabras simples.
- **Segundo orden:** muchas pestañas si hablas con muchas personas. El juego las reusa y se cierran con el clic central.
- **Inversión:** fallaría si no guarda el valor anterior (patrón «vuelve como lo tenías», como `chatClase`).
- **Círculo de competencia:** cambiar CVars ya lo hace Alfa (`Charla.lua`).

### CH8 · El chat del juego en el banco

- **Para el jugador:** lo del chat llega probado: que no te corte lo que escribes, que no se rompa en pelea y que deshacer deje todo igual.
- **H:** ver P5 (`api.lua:678`, `:683-699`, `:516-525`, `:740-768`; `mock.lua:50-55`).
- **KPI:** casos de chat que fallan con la 1.7.6 y pasan con la nueva: 0 → ≥ 12 (§10).
- **Archivos:**
  - nuevo `tools/banco/chat.lua`;
  - `api.lua` (`SetID` en `ChatFrameN`, `C_ChatInfo.GetNumReservedChatWindows`, `Constants.ChatFrameConstants`, `GetCVar` de `chatStyle` y `whisperMode`);
  - `LEEME.md`;
  - nueva prueba `tools/banco/prueba_177_pestanas.lua`.
- **Mapa ≠ territorio:** imitar el chat no imita la contaminación. El banco prueba orden, pelea y escritura; el sello se ve en el juego.
- **Primeros principios:** solo lo que Alfa usa, igual que en el código de referencia.
- **Segundo orden:** pruebas viejas que hoy dependen del comodín (`prueba_142_social.lua:55` pone `ChatFrameUtil = nil`) no deben cambiar. El chat del banco se carga solo cuando la escena lo pide.
- **Inversión:** fallaría si se vuelve un comodín que todo lo acepta. Cada función imita su archivo y su línea de Blizzard.
- **Círculo de competencia:** el banco es nuestro; lo conocemos.

---

## 10. Pruebas

### En el banco (`prueba_177_pestanas.lua`, con `tools/banco/chat.lua`)

1. **Plantilla Hermandad:**
   - se crea en el primer lugar libre (el 4, con 3 reservadas);
   - recibe GUILD, OFFICER y GUILD_ACHIEVEMENT, sin canales;
   - General no cambia;
   - un `CHAT_MSG_GUILD` llega a General y a Hermandad; un `CHAT_MSG_SAY`, solo a General.
2. **No te cambia de pestaña:** tras crear la de Grupo automática, la pestaña elegida sigue siendo la de antes.
3. **En pelea:** un aviso de grupo con `InCombatLockdown` no llama ninguna `FCF_*`; al terminar la pelea, la crea; 0 `ADDON_ACTION_BLOCKED`.
4. **Escribiendo:** con `ACTIVE_CHAT_EDIT_BOX` ocupado, espera; al soltar el chat, la crea. Con «im», nada te oculta la caja.
5. **Lleno:** con 7 propias ocupadas, no hay error, sale una sola línea y no se llama `FCF_ResetChatWindows`.
6. **La renombras:** Alfa no le cambia el nombre.
7. **La cierras** (clic central = `FCF_PopInWindow`): no se reabre en ese grupo.
8. **/reload** (`BANCO_RECARGA=2`): la pestaña sigue y Alfa la reconoce por número y nombre.
9. **Sales del grupo:**
   - fuera de pelea, se quita tras la gracia;
   - en pelea, espera;
   - en cada paso, lo del grupo llega al menos a una ventana.
10. **«Déjalo como estaba»:** General idéntico al de antes en grupos y canales; las pestañas de Alfa cerradas; las del jugador intactas.
11. **Canal oculto:** el de Alfa nunca entra en una pestaña de canales.
12. **Banda e instancia:** RAID, RAID_WARNING e INSTANCE_CHAT llegan a Grupo.
13. **Filtros:** cada filtro corre una vez por ventana que recibe el evento; Conexiones no corre de más.
14. **No leídos:** un mensaje del grupo con la pestaña escondida la marca, aunque el texto sea secreto; al elegirla se borra; el puntito no toma el ratón (`RATON_LIMPIO`).
15. **El viejo falla:** `tools/falla_antes.py` confirma que la prueba falla con HEAD (1.7.6).

### En el juego (Toxic; con el juego cerrado se instala, luego se juega)

1. Escribir en el chat y decirnos qué sale:
   - `/dump C_ChatInfo.GetNumReservedChatWindows()` (se espera 3);
   - `/dump GetCVar("chatStyle")`;
   - `/dump GetCVar("whisperMode")`.
2. `/console taintLog 1` y luego:
   - crear la plantilla Hermandad;
   - en pelea, lanzar un `/cast` escrito y una macro con `/cast`;
   - mandar un mensaje al grupo dentro de una mazmorra;
   - clic derecho en la pestaña nueva › «Configuración del chat» en pelea.

   Al salir, revisar `Logs/taint.log` (líneas con «Alfa») y `/alfa errores` (bloqueos).
3. Entrar a un grupo fuera de pelea, en pelea y mientras escribes; salir; entrar a una mazmorra del buscador; entrar a una banda.
4. /reload y volver a entrar: las pestañas siguen con su nombre y lo que reciben.
5. Renombrar, desacoplar y cerrar con el clic central; usar «Restablecer» del juego.
6. «Déjalo como estaba».
7. Susurros en su pestaña, prendido y apagado.

---

## 11. Restricciones, supuestos y dudas

### Restricciones (con su fuente)

- **Nada se manda solo al chat de otros.** (`docs/REGLAS-BLIZZARD.md:9`, `:26`)
- **Nunca `ShowUIPanel` desde Alfa** ⇒ Alfa no abre la Configuración del chat del juego. (CLAUDE.md, 1.4.3)
- **En pelea:** nada que atrape clics, nada pesado y ninguna ventana del juego abierta desde Alfa; lo que espere, con `N.FueraDeCombate`. (CLAUDE.md; `Nucleo.lua:918`)
- **Menos es más:** nada nuevo en el menú de Alfa y pocos avisos. (memoria «versión estable, menos es más»)
- **Una sola línea de Alfa por menú del juego.** (`AlfaMenuLinea`, `CopiarNombre.lua:68-69`)
- **Cada error, primero en el banco**, y la prueba falla con el código viejo. (memoria «pruebas que fallan primero»)
- **Secretos:** no se lee el texto ni el nombre sin `issecretvalue`. (CLAUDE.md, 1.2.0)
- **Textos:**
  - 200 letras como mucho;
  - claves con contexto;
  - 10 idiomas (`tools/textos.py generar`).

  (CLAUDE.md, 1.2.1 y 1.7.2)
- **Un ajuste nuevo** pasa por `tools/indice_ajustes.py`, `fabrica.py` y `ajustes_vivos.py`. (CLAUDE.md, 1.7.2 y 1.5.9)
- **Lugares:** 10 ventanas, 3 reservadas, 7 propias. (`ChatConstantsDocumentation.lua:214`; `Shared/FloatingChatFrame.lua:1-38`)
- **Nunca `FCF_ResetChatWindows`:** borra todas las pestañas del jugador. (l.1863)

### Supuestos (por confirmar)

- Forever reserva 3 ventanas: así lo dicen los datos de Toxic.
- La configuración del chat también vive en el servidor (comentario de `ChatFrameOverrides.lua:127`).
- Crear una pestaña desde Alfa no bloquea `/cast` escrito ni las macros: así se lee en el código, pero no está medido.
- El tipo de chat de la caja de General, escrito con el sello de Alfa (por el `OpenChat` que ya existe), podría contaminar las macros o el envío. No hay bloqueos guardados que lo muestren.
- Caben 3-4 pestañas nuevas sin el botón «más» con el chat de tamaño normal.
- El estilo de chat de Toxic (`im` o `classic`) no se conoce: `Config.wtf` no trae `chatStyle`.
- Forever usa el chat de instancia en el buscador: el General de Toxic lo recibe.
- El candado de mensajería en Forever ocurre en mazmorras o en pelea: no está medido.

### Dudas para Toxic

1. Al salir del grupo, ¿la pestaña Grupo se quita sola o se queda?
2. Lo del grupo y la hermandad, ¿sigue también en General (copiar) o solo en su pestaña (mudar)? Mi sugerencia: copiar lo social y mudar el botín y el comercio.
3. Además de Hermandad y Grupo, ¿qué plantillas quieres? ¿Susurros, Comercio, Botín?
4. Creaste pestañas «Clan» y «Hermandad» y las cerraste. ¿Por qué? ¿Salía todo repetido, no hallabas cómo dejar solo la hermandad, otra cosa?
5. ¿Usas macros con `/cast` en pelea? Sirve para saber qué tan a fondo probar la contaminación.
6. ¿Puedes escribir en el chat `/dump C_ChatInfo.GetNumReservedChatWindows()`, `/dump GetCVar("chatStyle")` y `/dump GetCVar("whisperMode")` y decirnos qué sale?
7. Crear pestañas obliga a romper una regla de hoy del chat de Alfa («no escribir nada en los marcos de Blizzard»). ¿Te parece bien, con la prueba en el juego como puerta antes de publicar?

---

### Otras ideas apuntadas (fuera de esta versión, sin evaluar a fondo)

- **Enter escribe a la hermandad en su pestaña.** Lo da el juego solo si la pestaña recibe un único grupo y con el estilo «im» (`ChatFrame.lua:245-276`). No hay que escribir atributos desde Alfa.
- **«Quién de tu hermandad se conecta», también en la pestaña Hermandad.** Esos avisos son mensajes del sistema; no se separan sin leer el texto.
