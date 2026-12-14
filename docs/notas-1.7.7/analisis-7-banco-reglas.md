# Alfa 1.7.7 · Área 7: restricciones y cómo se va a probar

**Lentes de esta área:** inversión (Munger: qué haría que salga mal) y círculo de competencia (Buffett: qué sabe el banco y qué solo sabe el juego).

- Fecha: 13/12/2026. Fase: solo análisis. Base: `main` en `4ae0cb64` (1.7.6 publicada; `tools/alfa.json:2` dice `"version": "1.7.6"`).
- Juego de referencia: `referencia/wow-ui-source`, rama forever, commit `bebcb6bf` «1.60.1 (70938)». El código del juego se cita como `git -C referencia/wow-ui-source show HEAD:Interface/AddOns/<ruta>`.
- **No se cambió nada** del repositorio ni del juego. Lecturas del juego: `python -I tools/leer_juego.py` (solo lectura, sin nombres) y una lectura de claves de `WTF/.../SavedVariables/Alfa.lua` sin imprimir nombres de cuenta ni de personaje.
- Scripts de apoyo (solo lectura), en esta misma carpeta: `api_attrs.py` (marcas de la documentación del juego por función y evento), `deprecadas.py` + `deprecadas_salida.txt` (globales que el juego solo define con la CVar de obsoletas), `delta_clases.py` (qué tan distintos se ven los colores de clase en las casillas de Curación).

Convención: **H** = hecho con evidencia (archivo:línea o comando y su salida). **I** = interpretación. **Supuesto** = no verificado; dice cómo verificarlo.

---

## 0. En corto

1. **Pestañas del chat (pedido 1).** Ninguna función de ventanas de chat está marcada como restringida (ni siquiera documentada), así que se puede hacer. Pero el juego pone cuatro límites que el banco hoy no ve:
   - tope de 10 ventanas contando las reservadas: `FCF_OpenNewWindow` no devuelve nada si no hay lugar;
   - lo que Alfa cree se guarda en la configuración del chat del personaje y se queda aunque se quite Alfa;
   - **cerrar** una pestaña (`FCF_Close`) pasa por `HideUIPanel`, que en combate y llamado desde un addon se niega, muestra el aviso de acción bloqueada y deja el chat a medias (la pestaña se esconde, la ventana no);
   - con el «bloqueo de mensajes» del juego, el texto y el autor llegan secretos y los filtros de los addons **ni se llaman**. Por eso la pestaña debe armarse con los **grupos de mensajes del juego**, que el juego reparte solo, y no copiando mensajes.
2. **Cuadritos distintos (pedido 2).** En mazmorras el nombre, la clase, el rol y el líder pueden llegar secretos. Pintar con ellos sí se puede: el juego acepta secretos en `SetStatusBarColor`, `SetVertexColor`, `FontString:SetText` y `C_ClassColor.GetClassColor`, aunque los llame un addon. Lo que no se puede es **calcular ni comparar** con ellos. Hoy el banco no sirve para juzgar si «se distinguen»: pinta 8 de las 9 clases del mismo color (`tools/banco/api.lua:271-272`) y pinta de verde una clase secreta, mientras el juego le pone su color.
3. **Ícono ligado al recuadro (pedido 3).** Es un botón seguro, así que mostrarlo, esconderlo o moverlo en combate está protegido. El banco imita bien esa parte (`tools/banco/mock.lua:784-918`). Lo urgente es otra cosa: **la prueba de hoy exige justo lo que Toxic llama error** (`tools/banco/prueba_170_acciones.lua:333-355`: al cerrar el recuadro, los botones quedan sueltos y a la vista). Hay que reescribirla primero, para que falle con el código de hoy, y preguntarle a Toxic qué quiere que pase si cierra el recuadro en plena pelea.
4. **Paquete de unas 20 mejoras.** Cada una dispara guardianes de `tools/prueba.py` (lista en la sección d). Si toca chat, grupo o botones seguros, necesita también lo que el banco aún no imita.
5. **Lo que el banco no puede saber** (círculo de competencia):
   - cuántas ventanas reserva Forever;
   - si `loadDeprecationFallbacks` viene prendida;
   - cuándo entran el bloqueo de mensajes y la identidad secreta;
   - los colores reales de las clases;
   - si crear pestañas desde un addon contamina algo que se vea.

   Todo eso va a 5 sondas de solo lectura en `/alfa confirmar` y a `docs/notas-1.7.7/pruebas-juego.md`.

---

## a) Reglas que limitan los cuatro pedidos

| # | Regla (fuente) | Pestañas del chat | Cuadritos de grupo | Ícono del objeto | Paquete de ~20 |
|---|---|---|---|---|---|
| 1 | **Regla 3 de Blizzard:** «Nada escribe solo en canales públicos… Los mensajes entre usuarios de Alfa son mensajes de addon (ocultos), con freno, y nunca dentro de instancias» (`docs/REGLAS-BLIZZARD.md:9`; casilla «Nada nuevo escribe solo en el chat de otros jugadores», `:26`) | Crear y llenar pestañas es local y cumple. Lo que Alfa ponga en la pestaña «Grupo» va con `AddMessage` en **tu** ventana, nunca con `C_ChatInfo.SendChatMessage`. Un aviso automático al grupo (al entrar o salir) queda prohibido | Anunciar marcas o roles al grupo: solo con clic | No aplica | Toda mejora social que hable al grupo o a la hermandad: solo con clic; entre usuarios de Alfa, mensajes de addon con freno (`R.PuedeEnviar`, `src/Alfa_Manada/Red.lua:163-174`) |
| 2 | **Regla 7:** «Nada juega por ti: lo que actúa necesita tu tecla o tu clic… fuera de combate cuando el juego lo pide» (`REGLAS-BLIZZARD.md:13`; casilla `:27`) | Crear o quitar pestañas: con tu clic la primera vez (o al aceptar una oferta) y fuera de combate | Lo que actúa (curar, marcar) sigue en botones seguros; las marcas, con botón seguro `type=raidtarget`, porque `SetRaidTarget` está restringida | Sigue siendo tu clic o tu tecla. Esconderlo o moverlo, fuera de combate | Lo mismo para cualquier botón nuevo |
| 3 | **Regla 8:** «si una API no responde (valores secretos, funciones apagadas en Forever), la función se apaga sola sin errores» (`REGLAS-BLIZZARD.md:14`) | Con el bloqueo de mensajes, lo que dependa de leer texto o autor se apaga solo. El reparto por grupos del juego sigue funcionando | Con la identidad secreta, lo que distinga a cada quien no puede salir de *leer* nombre, clase o rol. Si no hay con qué distinguir, se queda como está, sin error | No aplica | Toda lectura de unidad o de chat pasa por `issecretvalue` (`N.Leer`, `N.LeerNumero`; `docs/MAPA.md:25`) |
| 4 | **LEGAL, «Reglas para lo que venga» 1-5** (`docs/LEGAL.md:29-33`): ideas sí, copias no; código ajeno solo con licencia libre, aviso y crédito; ningún dato de sitios web; ningún arte del juego empaquetado (íconos por su ruta); nombres de otros addons solo para detectarlos | La idea de las «pestañas automáticas» existe en addons de chat: se toma solo la idea y el código se escribe desde cero. Si otro addon administra las pestañas, se detecta para no tocar sus ventanas | Íconos de rol y de marca por la ruta del juego; texturas nuevas con `tools/texturas_alfa.py` | Sin cambio | `tools/legal.py` falla si un aviso deja de viajar |
| 5 | **Reglas de la casa** (CLAUDE.md del proyecto y memorias): nada de capas que atrapen clics, tareas pesadas ni ventanas del juego abiertas desde Alfa en combate; **nunca `ShowUIPanel` desde Alfa** (`tools/trampas.py:16, 110, 218`); `SetPropagate*` y `SetPassThroughButtons` se bloquean en combate en *cualquier* marco (lección 1.7.0); «interfaz compacta y nada invasiva», «menos es más»; «un solo recuadro, nada flotando»; cada error del juego primero en el banco (`tools/falla_antes.py`) | Una pestaña nueva cambia algo que el jugador ya tenía: va como oferta y con «Déjalo como estaba». Cerrar pestañas, nunca en combate | Nada que tape el clic en el mundo | El ícono que se queda suelto al cerrar el recuadro contradice «nada flotando»: eso mismo es el pedido 3 | La prueba de cada mejora falla primero con el código de antes |
| 6 | **MAPA.md** «Si pasa esto, mira aquí» y «Para agregar algo nuevo» (`docs/MAPA.md:10, 13, 25, 31-38`) | Un bloqueo se resuelve con `HasRestrictions` en `referencia/` y `N.FueraDeCombate` o un botón seguro; en el banco, `NOTE("ADDON_ACTION_BLOCKED", …)` | — | — | Un ancla nunca toma el ratón (`K.SinRaton`); un gancho a un marco del juego va con `K.Enganchar`; toda prueba nueva termina con `RATON_LIMPIO` |

Límites que pone el juego, además de lo anterior (detalle en la sección b):

- **R5.** Tope de ventanas: de `C_ChatInfo.GetNumReservedChatWindows()+1` a `Constants.ChatFrameConstants.MaxChatWindows` (=10). Evidencia: `Blizzard_ChatFrameBase/Shared/FloatingChatFrame.lua:26-34` y `ChatConstantsDocumentation.lua:214`. `FCF_OpenNewWindow` devuelve `nil` si no hay lugar (`Mainline/FloatingChatFrame.lua:706-710`).
- **R6.** Lo que crea `FCF_OpenNewWindow` se guarda del lado del juego: el nombre (`SetChatWindowName`, vía `FCF_SetWindowName` sin `doNotSave`, `Mainline/FloatingChatFrame.lua:993-1030`, la llamada en `:1014`), los grupos de mensajes (`AddMessageGroup` llama `AddChatWindowMessages`, `Shared/ChatFrame.lua:69-78`), si se ve (`SetChatWindowShown`) y el acople (`FCF_DockFrame` llama `FCF_SaveDock`, `:1626-1661`, la llamada en `:1635`).
- **R7.** `FCF_Close` llama `HideUIPanel(frame)` y luego esconde la pestaña (`Mainline/FloatingChatFrame.lua:1766-1798`, la llamada en `:1779`). `HideUIPanel` se niega en combate si quien llama no es seguro y muestra el aviso de acción bloqueada (`Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:854-861` y `:905-923`).
- **R8.** Con el bloqueo de mensajes, los `CHAT_MSG_*` de jugadores traen secretos el texto, el autor y el GUID (`SecretInChatMessagingLockdown`, `ChatInfoDocumentation.lua`; `CHAT_MSG_GUILD` en `:1621-1647`), y el juego **no llama** los filtros de los addons (`Shared/ChatFrameFilters.lua:116`, `if canaccessvalue(...) then`).
- **R9.** Identidad secreta: `UnitName`, `UnitClass`, `UnitGUID`, `UnitGroupRolesAssigned`, `UnitIsGroupLeader`, etc. (`UnitDocumentation.lua`). Pintar con ellos sí se puede (AllowedWhenTainted); leerlos o compararlos, no. `Button:SetText` no acepta secretos desde un addon; `FontString:SetText` sí.
- **R10.** Marcas: `SetRaidTarget` está restringida; `GetRaidTargetIndex` devuelve secreto (`RaidMarkersDocumentation.lua`).
- **R11.** En un botón seguro, en combate están protegidas `Show`, `Hide`, `SetShown`, `SetPoint`, `ClearAllPoints`, `SetSize`, `SetScale`, `SetFrameLevel`, `EnableMouse`, `SetParent` y otras (`IsProtectedFunction` en `Simple*APIDocumentation.lua`). `SetAlpha` no lo está, pero un botón seguro con alfa 0 sigue tomando el clic: una pared invisible (`tools/banco/raton.lua:13-18`).
- **R12.** La protección sube a los padres: un marco que tiene adentro uno protegido también queda protegido (`tools/banco/mock.lua:784-800`, `heredar` en `:843`). Por eso desde la 1.7.0 los botones van como hijos de UIParent y no dentro del recuadro (`src/Alfa_Comodidades/Botones.lua:311-319`).

---

## b) Funciones restringidas, protegidas y secretas que tocan los pedidos

**Cómo marca el juego cada cosa** (`Blizzard_APIDocumentationGenerated`):

- `HasRestrictions`: un addon no la puede llamar en ciertos momentos. Sale «Alfa_X se ha bloqueado de una acción».
- `IsProtectedFunction`: un método protegido; en combate, sobre un marco protegido, se bloquea.
- `Secret*` dice cuándo una devolución llega secreta:
  - `SecretReturns`: siempre;
  - `SecretWhenUnitIdentityRestricted`: con la identidad restringida;
  - `SecretInChatMessagingLockdown`: con el bloqueo de mensajes.
- `SecretArguments` dice si se le pueden pasar secretos: `AllowedWhenTainted` (también desde un addon), `AllowedWhenUntainted` (solo desde código del juego) o `NotAllowed`.

**H: lo que hoy revisa `tools/restringidas.py`:** solo `HasRestrictions` (comando `python -I tools/restringidas.py --lista` → «RESTRINGIDAS: 283 funciones restringidas en el juego, 0 usos sin revisar»). **No** revisa:

- los métodos con `IsProtectedFunction` (de eso se encarga el detector de `mock.lua` en las escenas);
- las globales sin documentar (`FCF_*`, `GetRaidRosterInfo`, las de ventanas de chat);
- `HideUIPanel` (no está marcada, pero se niega en combate).

### b.1 Chat

| Función o evento | ¿Restringida? | ¿Secreta? ¿Cuándo? | Evidencia |
|---|---|---|---|
| `C_ChatInfo.SendChatMessage` | **Sí** (HasRestrictions, RestrictedForMacroChatMessages) | — | `ChatInfoDocumentation.lua`. Usos revisados: `src/Alfa_Combate/Medidor.lua:333`, `src/Alfa_Lya/Dia.lua:253`, `src/Alfa_Mazmorras/Podio.lua:373`, `motor/Alfa/Quests/PartyChat.lua:218` (en `tools/restringidas.json`) |
| `C_ChatInfo.PerformEmote` | **Sí** | — | `ChatInfoDocumentation.lua` |
| `C_ChatInfo.SendAddonMessage`, `SendAddonMessageLogged` | No | No acepta argumentos secretos (NotAllowed) | `ChatInfoDocumentation.lua` |
| `C_ChatInfo.InChatMessagingLockdown` | No | Nunca. «Returns true if API security restrictions regarding chat messaging are in effect» | `ChatInfoDocumentation.lua:293`. Alfa ya la usa para no enviar: `src/Alfa_Manada/Red.lua:163-174`, `motor/Alfa/Quests/PartyChat.lua:98-101` |
| `C_ChatInfo.GetNumReservedChatWindows` | No | Nunca | `ChatInfoDocumentation.lua`. Alfa no la usa (grep en `src/` y `motor/`: 0) |
| `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted` | No | Nunca | `ChatInfoDocumentation.lua`; `src/Alfa_Manada/Manada.lua:286` |
| `C_ChatInfo.GetChatLineText`, `GetChatLineSenderName`, `GetChatLineSenderGUID` | No | **Sí, con el bloqueo de mensajes** | `ChatInfoDocumentation.lua` |
| Eventos `CHAT_MSG_SAY`, `YELL`, `GUILD`, `OFFICER`, `PARTY`, `PARTY_LEADER`, `RAID`, `RAID_LEADER`, `RAID_WARNING`, `INSTANCE_CHAT`, `WHISPER`, `CHANNEL`, `SYSTEM`, `EMOTE`, `AFK`, `DND`, `BN_*`, `MONSTER_*` | — | **Sí, con el bloqueo:** `text`, `playerName`, `playerName2`, `guid`, `bnSenderID`… Nunca secretos (`NeverSecret`): `languageName`, `channelName`, `zoneChannelID`, `channelIndex`, `lineID`… | `ChatInfoDocumentation.lua` (`CHAT_MSG_GUILD`, `:1621-1647`) |
| `CHAT_MSG_LOOT`, `MONEY`, `ADDON`, `COMBAT_XP_GAIN`, `GUILD_ACHIEVEMENT` | — | No | `ChatInfoDocumentation.lua` |
| Filtros de mensajes (`ChatFrameUtil.AddMessageEventFilter`) | — | Si algún argumento es secreto, **el filtro del addon no se llama** | `Shared/ChatFrameFilters.lua:116` |
| `FCF_OpenNewWindow`, `FCF_Close`, `FCF_DockFrame`, `FCF_SetWindowName` | No documentadas (Lua del juego) | — | `Mainline/FloatingChatFrame.lua:706-756, 1766-1798, 1626-1661, 993-1030` |
| `GetChatWindowInfo`, `SetChatWindowName`, `SetChatWindowShown`, `AddChatWindowMessages`, `RemoveChatWindowMessages` | No documentadas (lado C). **Supuesto:** sin restricción, porque el juego las llama desde Lua normal | — | Llamadas en `Shared/ChatFrame.lua:69-78` y `Mainline/FloatingChatFrame.lua` |
| `HideUIPanel` / `ShowUIPanel` (`FCF_Close` usa `HideUIPanel`) | No marcadas, **pero se niegan en combate si quien llama no es seguro** y muestran el aviso de acción bloqueada | — | `UIParentPanelManager.lua:854-861` (`InCombatLockdown() and not issecure()`), `:871-903`, `:905-923` |
| `ChatFrame:AddMessage` (`ScrollingMessageFrameSecureMixin`) | No | Funciona como «barrera de elevación segura»: un addon la puede llamar sin contaminar la ventana | `Blizzard_SharedXML/ScrollingMessageFrame.lua:796-808` |
| `NUM_CHAT_WINDOWS`, `ChatFrame_AddMessageEventFilter`, `ChatFrame_AddMessageGroup`, `ChatFrame_OpenChat`, `ChatEdit_InsertLink`, `ChatEdit_GetActiveWindow`, el `SendChatMessage` global | **Solo existen con la CVar `loadDeprecationFallbacks` prendida** | — | `Blizzard_DeprecatedChatInfo/Deprecated_ChatFrame.lua:4` (`if not GetCVarBool("loadDeprecationFallbacks")`), `:18, :37, :43, :51, :74, :94`; `Deprecated_ChatInfo.lua:4, :8` |
| El estado de las pestañas (si parpadean, su alfa) | — | — | El juego lo guarda fuera de la pestaña «because incoming chat messages, which can be handled from tainted addon filters, would otherwise taint the frame» (`Shared/ChatFrameUtil.lua:57-91`). **I:** Blizzard protege el chat contra la contaminación de los addons, y crear pestañas desde Alfa es tocar ese terreno |

### b.2 Grupo y unidades

| Función | ¿Restringida? | ¿Secreta? ¿Cuándo? | Evidencia |
|---|---|---|---|
| `UnitName` | No | **Sí**: `SecretWhenUnitNameIdentityRestricted` (acepta secretos aun desde un addon) | `UnitDocumentation.lua` |
| `UnitClass`, `UnitClassBase`, `UnitGUID`, `UnitFullName`, `UnitNameUnmodified`, `UnitRace`, `UnitSex`, `UnitTokenFromGUID` | No | **Sí**: `SecretWhenUnitIdentityRestricted` | `UnitDocumentation.lua` |
| `UnitGroupRolesAssigned` | No | **Sí**: identidad restringida | `UnitDocumentation.lua:1318` |
| `UnitIsGroupLeader`, `UnitIsGroupAssistant`, `UnitIsRaidOfficer`, `UnitInRaid` | No | **Sí**: identidad restringida | `UnitDocumentation.lua`. Alfa ya lo cuida: `src/Alfa_Curacion/Marcos.lua:1739-1744` (`diriges()`) |
| `UnitIsUnit` | No | **Sí** cuando la comparación de unidades está restringida (`RequiresComparableUnitTokens`) | `UnitDocumentation.lua` |
| `UnitHealth`, `UnitHealthPercent`, `UnitHealthMax`, `UnitInRange` | No | **Sí** (`SecretReturns`; con curva; cuando la vida máxima está restringida) | `UnitDocumentation.lua` |
| `UnitIsAFK` | No | Sí, con el bloqueo de mensajes | `UnitDocumentation.lua` |
| `UnitInParty`, `UnitExists`, `UnitIsConnected`, `UnitIsDeadOrGhost`, `UnitIsPlayer`, `UnitLevel`, `UnitFactionGroup`, `UnitIsVisible`, `UnitInSubgroup` | No | Sin marca | `UnitDocumentation.lua` |
| `UnitSetRole`, `UnitSetRoleEnum` | **Sí** | — | `UnitRoleDocumentation.lua` |
| `UnitGetAvailableRoles` | No | Identidad restringida | `UnitRoleDocumentation.lua` |
| `GetRaidRosterInfo`, `GetNumGroupMembers`, `IsInGroup`, `IsInRaid`, `GetNumSubgroupMembers` | No documentadas. **Supuesto:** no restringidas | ¿? | El juego las usa en `Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua:293`, `CompactRaidFrameContainer.lua:396` y `UnitFrameUtil.lua:240` |
| `C_PartyInfo.InviteUnit`, `RequestInviteFromUnit` | No (`RequiresValidInviteTarget`) | — | `PartyInfoDocumentation.lua` |
| `C_PartyInfo.ConvertToRaid`, `ConvertToParty`, `DoReadyCheck`, `DoCountdown`, `PromoteToLeader`, `PromoteToAssistant`, `DemoteAssistant`, `UninviteUnit`, `SetLootMethod`, `SetEveryoneIsAssistant`, `SetRestrictPings` | **Sí** | — | `PartyInfoDocumentation.lua` |
| `C_PartyInfo.LeaveParty`, `IsGUIDInGroup` | No | — | `PartyInfoDocumentation.lua` |
| `SetRaidTarget`, `ClearRaidMarker`, `PlaceRaidMarker`, `RemoveRaidTargets` | **Sí** | — | `RaidMarkersDocumentation.lua`. Alfa usa un botón seguro `type=raidtarget, action=set` (`tools/banco/prueba_143_combate.lua:410-413`) |
| `GetRaidTargetIndex` | No | **Sí** (`SecretReturns`) | `RaidMarkersDocumentation.lua` |
| `IsRaidMarkerActive`, `GetNextAvailableRaidTargetMarkerIndex` | No | Sí, con el bloqueo de mensajes | `RaidMarkersDocumentation.lua` |
| `C_Secrets.ShouldUnitIdentityBeSecret(unit)` | No | Nunca: dice si la identidad de esa unidad va secreta | `SecretPredicateAPIDocumentation.lua:305`. Alfa no la usa (grep: 0) |
| `C_RestrictedActions.IsAddOnRestrictionActive(tipo)`, `GetAddOnRestrictionState` | No | Nunca. Tipos: Combat 0, Encounter 1, ChallengeMode 2, PvPMatch 3, Map 4, **Chat 5** | `RestrictedActionsDocumentation.lua`; `RestrictedActionsConstantsDocumentation.lua:19-31`. Alfa no la usa (grep: 0) |

### b.3 Dibujar con secretos: lo que permite distinguir sin leer

| Método | ¿Protegido? | ¿Acepta secretos desde un addon? | Evidencia |
|---|---|---|---|
| `StatusBar:SetStatusBarColor`, `Region:SetVertexColor`, `SetVertexColorFromBoolean`, `Frame/Region:SetAlpha`, `SetAlphaFromBoolean` | No | **Sí** (AllowedWhenTainted) | `SimpleStatusBarAPIDocumentation.lua`, `SimpleRegionAPIDocumentation.lua`, `SimpleFrameAPIDocumentation.lua` |
| `FontString:SetText`, `SetFormattedText`, `SetTextColor` | No | **Sí** | `SimpleFontStringAPIDocumentation.lua` |
| `Texture:SetTexture`, `SetAtlas`, `SetColorTexture` | No | **Sí** | `SimpleTextureBaseAPIDocumentation.lua` |
| `C_ClassColor.GetClassColor(clase)` | No | **Sí** | `ClassColorDocumentation.lua`. Alfa ya lo usa con la clase secreta: `src/Alfa_Curacion/Color.lua:150-157` |
| `Button:SetText`, `Button:SetFormattedText` | No | **No** (AllowedWhenUntainted): el nombre secreto va en un FontString, nunca en el texto de un botón | `SimpleButtonAPIDocumentation.lua` |

**I:** el pedido 2 puede distinguir a cada quien **pintando** con lo secreto (color de clase, nombre) y con lo que no es secreto (el número de casilla, el grupo, la posición que da la cabecera). Lo que no puede es **elegir** un color con el nombre o la clase (por ejemplo, un tono distinto para cada nombre): eso los compara o los mide, y en una mazmorra se rompe. Errores así ya salieron en el juego: `tools/leer_juego.py` §2 trae «attempt to compare a secret boolean value (execution tainted by 'Alfa_Inicio')» (1.3.7) y «attempt to compare local 'vel' (a secret number value…)» (`Alfa_Rutas/Rastreador.lua:1007`, 1.3.9).

### b.4 Botones seguros: el ícono del objeto

| Método | ¿Protegido en combate? | Evidencia |
|---|---|---|
| `Show`, `Hide`, `SetShown`, `Raise`, `Lower`, `SetFrameLevel`, `SetFrameStrata`, `SetScale`, `SetToplevel`, `SetID`, `EnableMouse`, `EnableKeyboard`, `SetClampedToScreen`, `SetHitRectInsets`, `StartMoving`, `StopMovingOrSizing` | **Sí** (IsProtectedFunction) | `SimpleFrameAPIDocumentation.lua`, `SimpleScriptRegionAPIDocumentation.lua` |
| `SetPoint`, `SetAllPoints`, `ClearAllPoints`, `SetSize`, `SetWidth`, `SetHeight`, `SetParent` | **Sí** | `SimpleScriptRegionResizingAPIDocumentation.lua`, `SimpleScriptRegionAPIDocumentation.lua` |
| `Button:Enable`, `Disable`, `RegisterForClicks` | **Sí** | `SimpleButtonAPIDocumentation.lua` |
| `SetAttribute` | La documentación no la marca, pero en un marco protegido en combate el juego la bloquea (regla de la casa desde la 1.3.0: «nunca SetAttribute en combate»; el banco la trata como protegida en `mock.lua`) | `SimpleFrameAPIDocumentation.lua`; CLAUDE.md (1.3.0) |
| `SetAlpha` | No, pero un botón seguro a alfa 0 sigue tomando el clic | `SimpleFrameAPIDocumentation.lua`; `tools/banco/raton.lua:13-18` |
| `SetPropagateKeyboardInput` | **HasRestrictions**. Ya mordió en el juego: lo guardado tiene `AlfaKitDialogo:SetPropagateKeyboardInput()` bloqueado con la 1.6.1 | `SimpleFrameAPIDocumentation.lua`; `python -I tools/leer_juego.py` §2 |

**H:** el ícono es `AlfaQuestItemButton`, creado como `CreateFrame("Button", nombre, UIParent, "SecureActionButtonTemplate")` (`src/Alfa_Comodidades/Botones.lua:509`). Tiene su tecla: `<Binding name="CLICK AlfaQuestItemButton:LeftButton"…/>` (`motor/Alfa/Bindings.xml:40`).

---

## c) Fidelidad del banco en las cuatro áreas

El banco es Lua 5.1 con lupa: `tools/banco/mock.lua`, `api.lua`, `fiel.lua` (con `BANCO_FIEL=1`), `comun.lua`, `raton.lua` y `marcos.lua` (este último solo trae marcos de mapas, no de unidades), todo cargado por `run.py`. Dos datos explican la mayoría de los engaños:

- **H:** toda global que el banco no conoce se vuelve un **comodín**: acepta índices y llamadas y siempre devuelve `nil` (`tools/banco/api.lua:740-769`; el comodín, en `mock.lua:50-55`). Solo devuelven `nil` los nombres de otros addons y los que empiezan con `Alfa`.
- **H:** los métodos de marco que el banco no conoce sí fallan con ruido (`frame_mt.__index` devuelve `Frame[k]`, `mock.lua:82-84`). **I:** una función del juego mal escrita pasa callada en el banco; un método mal escrito, no.

### c.1 Ventanas y pestañas del chat

| | Detalle |
|---|---|
| **Lo que hay** | `ChatFrame1..10` con su pestaña, fondo y caja de escribir (`api.lua:683-698`); las 3-10 escondidas; `NUM_CHAT_WINDOWS = 10` siempre (`:686`); `DEFAULT_CHAT_FRAME:AddMessage` solo cuenta (`PRINTED`, `:699`); `C_ChatInfo` con 3 funciones de mensajes de addon (`:678`); `C_CVar.GetCVarBool` siempre `false` (`:679`). Los filtros de Alfa se prueban llamándolos a mano (`prueba_137_comodidades.lua:292-398`, con un mensaje secreto en `:391`); `prueba_142_social.lua:55` pone `ChatFrameUtil = nil` para probar el respaldo |
| **Lo que falta** (H: `grep -c -E "FCF_\|ChatTypeGroup\|ChatFrameUtil\|HideUIPanel\|GetRaidRosterInfo\|GetNumReservedChatWindows\|InChatMessagingLockdown\|ShouldUnitIdentityBeSecret"` da **0** en `api.lua`, `mock.lua`, `fiel.lua`, `comun.lua` y `run.py`) | `FCF_OpenNewWindow`/`FCF_Close`/`FCF_DockFrame`/`FCF_GetChatWindowInfo`; `ChatTypeGroup`; los métodos `AddMessageGroup`/`RemoveMessageGroup`/`RemoveAllMessageGroups` de cada ventana; `GetChatWindowInfo`/`SetChatWindow*`; el tope de 10 con ventanas reservadas; que la configuración siga ahí tras un `/reload`; el reparto de `CHAT_MSG_*` a las ventanas que tienen ese grupo; `ChatFrameUtil` (es comodín); `HideUIPanel` negándose en combate; el bloqueo de mensajes (secretos más filtros que no corren); `UPDATE_CHAT_WINDOWS`; las ventanas temporales de susurros (ids mayores que 10); y que las globales obsoletas solo existan con la CVar |
| **Imitación que haría fallar el código de hoy** | (1) Una escena con las globales obsoletas apagadas y un `ChatFrameUtil.OpenChat` de verdad: «clic en un comando de la lista escribe `/alfa x`» falla, porque `Co.Escribir` solo prueba `ChatFrame_OpenChat` (`src/Alfa_Nucleo/Comandos.lua:249-253`). Hoy también falla en el banco, pero sin que nadie lo mire: el comodín es una tabla, así que `type(ChatFrame_OpenChat) == "function"` da `false`. (2) Para la función nueva, cualquier prueba de «sale la pestaña Grupo al entrar en un grupo» falla con el código de hoy, porque no existe; esa es la prueba que falla primero |
| **Dónde engaña (mapa ≠ territorio)** | Un `FCF_OpenNewWindow("Grupo")` devuelve `nil` en el banco, igual que en el juego cuando ya no hay lugar, así que una prueba no distingue «lleno» de «no existe». Un `ChatTypeGroup["PARTY"]` da otro comodín. `NUM_CHAT_WINDOWS` existe aunque la CVar esté «apagada» (`GetCVarBool` da `false`): el banco está apagado y prendido a la vez. Ningún mensaje llega a ninguna pestaña, así que no hay forma de probar «lo del grupo cae en Grupo». Cerrar en combate «funciona» |

### c.2 Cabeceras de grupo y banda (5 a 40)

| | Detalle |
|---|---|
| **Lo que hay** | Sueltas, cada una en su escena: una cabecera de grupo que arma casillas al pedirlas por `startingIndex` (`prueba_172_casillas.lua:10-37`); las 8 cabeceras de banda y su controlador de estado (`prueba_130_curacion.lua:298-325`); macros de `raid40` (`prueba_137b_curacion.lua:189-211`); 5 casillas armadas a mano con los **9 colores reales de clase** puestos localmente (`prueba_138_curacion.lua:160-169`) y con secretos (`:262`); una banda de 40 con nombres y clases para medir oyentes (`prueba_143_nucleo.lua:568-585`); un grupo de 5 con roles y secretos (`serie150_secretos.lua:18-37`); grupos de 3 en `manada170.lua:166-174` |
| **Lo que falta** | En la base: `UnitClass()` siempre devuelve guerrero (`api.lua:30`); `IsInGroup`/`IsInRaid` en `false` y `GetNumGroupMembers` en 0 (`:46-49`); **8 de las 9 clases comparten el color (0.5, 0.5, 0.9)** (`:271-272`), así que 28 de los 36 pares de clases son idénticos; no hay `GetRaidRosterInfo` (grupo, rol, quién reparte); nadie asigna a cada casilla su `unit` (`raidN`), su orden y su grupo como lo hace `SecureGroupHeader_Update` (`SecureGroupHeaders.lua:394` y siguientes); no hay un mundo de banda compartido; no hay medida de «se distinguen» |
| **Imitación que haría fallar el código de hoy** | Una banda de 20 con los colores reales y la regla «dos casillas vecinas deben diferir en algo más que el nombre»: con el código de hoy, los de la misma clase solo difieren en el nombre (misma barra, misma fórmula `r*k+base`, `src/Alfa_Curacion/Marcos.lua:557-563`). H, con `python -I delta_clases.py`: con un reparto típico de 20, **16 de 190 pares** de casillas pintan la barra exactamente igual; con 40, **84 de 780** |
| **Dónde engaña** | (1) Con los colores de la base, cualquier prueba de «se distinguen» sale mal por culpa del banco. (2) **Color secreto:** el `C_ClassColor.GetClassColor` del banco busca `RAID_CLASS_COLORS[f]` (`api.lua:275`); con una clase secreta (un userdata) no encuentra nada y devuelve `nil`. Entonces `src/Alfa_Curacion/Color.lua:150-161` cae al verde (`M.VERDE`, `:160-161`). En el juego esa función acepta secretos (AllowedWhenTainted) y la barra sale **con el color de la clase**. El banco pinta distinto que el juego justo en mazmorras. (3) Los secretos del banco se prenden por función y para todos (`SECRETOS_PRENDER`), no por unidad ni por lugar, como hace `C_Secrets.ShouldUnitIdentityBeSecret(unit)` |

### c.3 Botones seguros en combate

| | Detalle |
|---|---|
| **Lo que hay (bueno)** | El detector de lo protegido en pelea (`mock.lua:784-918`): las plantillas `Secure*` quedan protegidas; la protección sube a los padres (`heredar`, `:843`; UIParent y WorldFrame no cuentan); `FUNCIONES_PROTEGIDAS` sale de la documentación del juego (`:801`); `ADDON_ACTION_BLOCKED` más `BLOQUEOS_BANCO` (`:800`); `RESTRINGIDAS_EN_PELEA` en cualquier marco (`:893`); `PLAYER_REGEN_DISABLED` llega justo antes del candado. `fiel.lua` agrega `SetID` protegido (`:157-170`). `prueba_170_acciones.lua` pelea con `pelear()`/`calmar()` (`:194-197`) y cuenta los bloqueos |
| **Lo que falta** | Los fragmentos seguros (`SecureHandlerClickTemplate`, `_onclick`, `GetFrameRef`) no corren como en el entorno restringido; `issecure()` y la contaminación (`securecallfunction` solo llama, `api.lua:150`), así que `HideUIPanel` nunca se niega; las teclas `CLICK` sobre un botón escondido |
| **Imitación que haría fallar el código de hoy** | No hace falta: el código de hoy acierta en combate. El cambio nuevo (esconder al cerrar) sí cae bajo este detector si se hace en pelea sin esperar |
| **Dónde engaña** | Si la solución usa un fragmento seguro (opción O2), el banco no puede decir si funciona en combate: solo el juego |

### c.4 El recuadro (abrir, cerrar, plegar, mover)

| | Detalle |
|---|---|
| **Lo que hay** | `prueba_170_acciones.lua`: 36 combinaciones de lugar, ancho y escala (hasta `:172`); «plegada, y sin guía» (`:177-187`: plegada los botones siguen adentro; sin guía, lo que empieza una misión va en «A LA MANO»); dos pantallas; «sin el recuadro andan sueltos, y al volver entran» (`:333-355`); «quieto, no se vuelven a poner». También `prueba_170_recuadro` (todas las guías), `recuadro170.lua` y `galeria170_recuadro.lua` |
| **Lo que falta** | Cerrar **en combate** (la única escena que cierra, `prueba_170_acciones.lua:335`, lo hace fuera de pelea; grep de `Rs.Ocultar\|OcultarConAviso\|ui.shown\|ui.instance` en las pruebas: solo esa línea); cerrar con la **×** de verdad (`Rs.OcultarConAviso`, `src/Alfa_Rutas/Rastreador.lua:554`) en vez de `Rs.Ocultar` directo; entrar al juego con el recuadro cerrado (`ui.shown=false`) y un objeto que empieza misión en las bolsas; la tecla del objeto con el recuadro cerrado; `ui.instance = "hide"` |
| **Imitación que haría fallar el código de hoy** | La regla nueva, «cerrado el recuadro, el ícono no se ve», falla con el código de hoy, porque `prueba_170_acciones.lua:337` exige lo contrario: `REVISA(b:IsShown() and b:GetWidth() == 36 and b.Etiqueta:IsShown() …, "sueltos no vuelven a ser los de siempre")`. La causa está en `src/Alfa_Rutas/Rastreador.lua:1981-1988` («Sin el recuadro a la vista, sueltos en su lugar de siempre») y en `src/Alfa_Comodidades/Botones.lua:311-319, 327-338` (`sueltos()`) |
| **Dónde engaña** | En lo guardado del juego de Toxic, `ui.shown = false`: tenía el recuadro cerrado la última vez que se guardó (lectura de claves de `Alfa.lua`, sección `ui`: `shown false`). Es justo el caso del pedido 3, y el banco no lo cubre al entrar |

---

## d) Guardianes de `tools/prueba.py` que la 1.7.7 tiene que pasar

H: `GUARDIANES` en `tools/prueba.py:826-828`; `g_claves` corre `claves.py`, `juego.py`, `ajustes_vivos.py` y `mensajes.py` (`:498-517`). Los demás son escenas especiales (`:264-289`) o pasos de `docs/VERSIONES.md`. Una línea por guardián: qué pide y **cuándo** lo dispara esta versión.

| Guardián | Qué pide | Cuándo salta en la 1.7.7 |
|---|---|---|
| `visual` (`tools/regresion.py`) | Las pantallas de referencia no cambian sin aceptarlas | Al cambiar el recuadro, las casillas de grupo o la página de Comodidades: `--aceptar` al cerrar la versión, después de verlas |
| `orillas`, `texturas`, `texturas_propias`, `bordes` | Texturas propias y al día; nada de arte del juego empaquetado | Si se agregan íconos nuevos (rol, número de casilla): con `tools/texturas_alfa.py`; los del juego, por su ruta |
| `globales` (`tools/globales.py`) | Ninguna global por accidente; ningún nombre de marco que pise una API del juego (regla 1.4.0) | Marcos nuevos con nombre (por ejemplo, una pestaña o un botón «×» seguro): el nombre empieza con `Alfa` |
| `latidos` (`tools/latidos.py`) | Todo `SetLooping` arranca con `K.Latir` o con la guarda de «Menos movimiento» | Si la pestaña o la casilla parpadean (aviso de mensaje, líder) |
| `idiomas` (`textos.py aldia`) | `src/Alfa_Nucleo/Idiomas/<loc>.lua` al día con `textos/<loc>/*.json` | Cada texto nuevo («Grupo», «Hermandad», botones, avisos): correr `.venv/Scripts/python -I tools/textos.py generar`. **Ojo:** el nombre de una pestaña lo guarda el juego en el idioma con que se creó (supuesto: verificar cambiando de idioma) |
| `legal` (`tools/legal.py`) | Avisos de licencia y créditos que viajan; nombres de addons solo para detectar | Si se detecta otro addon de chat o de marcos para convivir con él: el nombre solo en esa detección |
| `claves` (`tools/claves.py`) | Cada ajuste con valor de fábrica (o `N.AjusteLibre`); sin claves de reloj repetidas; sin números de migración repetidos | Ajustes nuevos (`chat.*`, `curacion.*`, `qol.*`). La siguiente migración es la **15** (las de hoy llegan a 14: grep `N.Migracion(` → 12, 13, 14) |
| `juego` (`tools/juego.py`) | Eventos y `C_X.Y` que existen en `referencia/` | `UPDATE_CHAT_WINDOWS`, `GROUP_ROSTER_UPDATE`, `C_ChatInfo.GetNumReservedChatWindows`… existen. **No revisa globales sueltas** (`FCF_*`, `ChatFrame_*`): una global obsoleta o mal escrita pasa (ver candidato K4) |
| `ajustes_vivos` | Ningún ajuste visible que nadie lea | Cada casilla nueva en Ajustes |
| `mensajes` | Ningún `N.Escuchar` sin quien lo emita | Si el recuadro avisa «me cerré» o «me abrí» con un mensaje nuevo |
| `restringidas` (`tools/restringidas.py`) | Uso nuevo de una función `HasRestrictions` revisado en `tools/restringidas.json` | `SetRaidTarget` directo (no: botón seguro), `C_PartyInfo.*` de líder, `SendChatMessage`, `SetPropagate*` |
| `memoria` (`tools/memoria.py`) | Techo en KB por clave de lo guardado | Si Alfa guarda una foto de la configuración del chat para «Déjalo como estaba» |
| `secretos` | Que nadie escriba `N.Leer(x) or x` | Toda lectura nueva de unidad o de chat |
| `trampas` (`tools/trampas.py`) | `local a, b = X and f()`, `ShowUIPanel` en `src/`, `pairs` en un bucle que cede | **No cubre** `HideUIPanel(` ni `FCF_Close(` (candidato K7) |
| `red` (`tools/red.py`) | Letras de la Red sin repetir; `docs/RED.md` al día | Si alguna mejora social manda algo entre usuarios de Alfa |
| `notas` (`tools/notas_version.py`) | La versión de `tools/alfa.json` tiene su entrada en `M.NOTAS` (título y de 3 a 7 puntos, con su inglés) | En cuanto se suba a 1.7.7 |
| `mapa` (`tools/mapa.py`) | `docs/MAPA.md` al día; cada archivo con cabecera | Cada archivo nuevo de `src/` (por ejemplo `Alfa_Comodidades/Pestanas.lua`) |
| `cliente`, `datos`, `datos_py`, `botin`, `objetos`, `valor`, `mapas`, `guias`, `viajes`, `pisos`, `talentos`, `polestar`, `parecido`, `prisa`, `cartel`, `leer_juego` | Lo suyo | No aplican salvo que la mejora toque su área (`parecido` y `polestar` siempre en 0) |
| Escena `prueba_147_fabrica.lua` + `tools/fabrica.py` | Valores de fábrica contra `tools/banco/referencia/fabrica.json` | Cada ajuste nuevo o cambiado: `--aceptar`. Si cambiar un valor de fábrica no debe tocar a quien nunca lo cambió: migración |
| Escena `prueba_botones.lua` + `tools/botones.json` | Ningún botón nuevo sin nombre, vacío sin salida ni sin efecto visible | Botones nuevos («Crear pestaña», «Quitar», «Déjalo como estaba») |
| Escena `prueba_172_buscador.lua` + `tools/indice_ajustes.py` | El índice del buscador igual a lo que tienen las páginas (`prueba_172_buscador.lua:70-104`) | Cada ajuste nuevo en una página propia: correr `.venv/Scripts/python -I tools/indice_ajustes.py` (`docs/VERSIONES.md:29`) |
| Escena `prueba_ajustes.lua` (3 fases) | Migraciones con una cuenta vieja | Si hay migración 15 |
| Escena `prueba_140_dia.lua` (fugas por pieza, `BANCO_SECRETOS=azar`, `BANCO_PELEA=azar`) | Ninguna pieza crece tres días seguidos | Si la pestaña o las casillas crean marcos cada vez que entras a un grupo, eso es fuga |
| `RATON_LIMPIO` (al final de cada escena) | Nada de Alfa toma el ratón sin verse | El ícono escondido y la «×» segura no deben quedar como pared invisible |
| `tools/llegadas.py` (a mano, al cerrar) | En qué versión llegó cada ajuste (`/alfa seguro`) | Ajustes nuevos de la 1.7.7 |
| Fuera de `prueba.py`, de `docs/VERSIONES.md`: `tools/revisar.py`, `tools/humo.py`, `tools/textos.py estado` | Valores truncados, humo, traducciones | Siempre, antes de instalar |

---

## e) Plan de pruebas (esqueleto)

Las escenas nuevas usan `tools/banco/plantilla_prueba.lua` (`PRUEBA_AREA`, `PRUEBA_ENTRAR`, `PASO`, `REVISA`, `RATON_LIMPIO` al final, `PRUEBA_FIN`). Cada arreglo de un error, con `tools/falla_antes.py` mostrando que la prueba falla con HEAD.

### e.1 Pestañas del chat: `prueba_177_pestanas.lua` (necesita K1)

| Paso | Banco (qué se imita y qué se revisa) | Juego (lo que mira Toxic) |
|---|---|---|
| 1. Crear «Hermandad» con un clic | Una sola ventana nueva, con los grupos `GUILD` (y `OFFICER` si se pide); General sin cambios; nombre en español; ningún `SendChatMessage` (contador en 0) | Que aparezca a la derecha de General y que lleguen los mensajes de la hermandad |
| 2. Sin lugar (10 ventanas ocupadas, o las reservadas más las suyas) | `FCF_OpenNewWindow` devuelve `nil`: aviso claro, sin error de Lua | — |
| 3. «Grupo» sola | `GROUP_ROSTER_UPDATE` con `IsInGroup` en `true`: sale una vez, también tras 5 cambios de gente y tras `/reload` (`BANCO_RECARGA=2`). En banda suma `RAID`, `RAID_LEADER`, `RAID_WARNING` e `INSTANCE_CHAT` | Entrar a un grupo y ver que la pestaña sale una vez |
| 4. Salir del grupo **en plena pelea** | Nada de `ADDON_ACTION_BLOCKED` (con `HideUIPanel` negándose en combate); lo que toque se hace al acabar la pelea | Salir del grupo peleando: ningún aviso rojo |
| 5. No pisar lo del jugador | Si ya hay una pestaña «Grupo», o una con `PARTY`, no se duplica. «Déjalo como estaba» quita **solo** lo que Alfa creó, y la foto de la configuración (nombres, grupos por ventana, si se ve, acople, canales) queda igual que al empezar | Apagar la función y ver el chat como estaba |
| 6. Bloqueo de mensajes | Con `InChatMessagingLockdown` en `true` y texto, autor y GUID secretos: los mensajes del grupo siguen cayendo en «Grupo» (los reparte el juego) y ningún código de Alfa compara un secreto | En una mazmorra, ¿siguen llegando a la pestaña? |
| 7. Final | `RATON_LIMPIO` | — |

### e.2 Cuadritos distintos: `prueba_177_cuadritos.lua` (necesita K2 y K3)

| Paso | Banco | Juego |
|---|---|---|
| 1. Banda de 20 y de 40, con las 9 clases y los colores reales | Por cada casilla, una «firma visible» (color de la barra en escalones, ícono de rol, número o grupo, marca, texto). Se cuentan los **pares vecinos sin un rasgo que los distinga** además del nombre. Hoy: 16 de 190 pares con la barra idéntica (20) y 84 de 780 (40) | Captura de una banda o de un grupo real; Toxic dice si reconoce a cada quien en 2 segundos |
| 2. Identidad secreta (nombre, clase, rol, líder y GUID secretos) | Ningún error de Lua; los rasgos que no son secretos siguen distinguiendo; la barra pinta el color de clase por la ruta del secreto (con K3, el banco pinta lo mismo que el juego) | Una mazmorra: ¿se ven igual de distintos que afuera? |
| 3. Combate | Ningún `SetPoint`, `SetSize` ni `Show` en una casilla segura en pelea (`BLOQUEOS_BANCO`) | — |
| 4. Medida de tiempo | `GROUP_ROSTER_UPDATE` con 40 personas por debajo del tope de un cuadro (25 ms, como `prueba_172_paginas`) | `/alfa rendimiento` en una banda |
| 5. Final | `RATON_LIMPIO` | — |

### e.3 Ícono del objeto ligado al recuadro: reescribir `prueba_170_acciones.lua:333-355` y agregar `prueba_177_icono.lua` (K6)

| Paso | Banco | Juego |
|---|---|---|
| 1. Recuadro abierto y un objeto que empieza misión en las bolsas | El ícono va adentro (fila «Ahora» o «A LA MANO») | — |
| 2. Cerrar con la **×** (`Rs.OcultarConAviso`), fuera de pelea | El ícono **no se ve**; ningún botón suelto. **Falla con HEAD** (`:337` exige lo contrario) | Cerrar con la × y que el ícono se vaya con el recuadro |
| 3. Cerrar en plena pelea | Ningún `ADDON_ACTION_BLOCKED`; el ícono se esconde al acabar la pelea (O1) o al instante (O2, solo se ve en el juego) | Cerrar peleando: ningún aviso rojo; ¿cuándo se fue el ícono? |
| 4. Plegar y desplegar; mover el recuadro | El ícono sigue adentro (ya pasa: `:177-187` y las 36 combinaciones) | — |
| 5. Entrar con el recuadro cerrado (`ui.shown=false`) | Al entrar el ícono no sale suelto | `/reload` con el recuadro cerrado |
| 6. `qol.buttonDock = false` | Sueltos, como hoy (sin cambio para quien no los quiere adentro) | — |
| 7. `ui.combat = "hide"` | Según lo que diga Toxic (hoy se quedan a propósito: `prueba_170_acciones.lua:345-352`) | — |
| 8. La tecla del objeto con el recuadro cerrado | Según lo que diga Toxic | Usar la tecla con el recuadro cerrado |
| 9. Final | `RATON_LIMPIO`: lo escondido no toma el ratón | — |

### e.4 Para cada una de las ~20 mejoras (plantilla)

Cada mejora responde, antes de escribirse:

1. ¿Toca algo protegido en combate? Si sí: `N.FueraDeCombate` y un paso con `pelear()`.
2. ¿Lee algo que puede ser secreto? Si sí: `issecretvalue` y un paso con `SECRETOS_PRENDER`.
3. ¿Escribe en el chat de otros? Solo con clic, revisado en `restringidas.json`.
4. ¿Crea un ajuste? Entonces `fabrica`, `claves`, `ajustes_vivos`, `indice_ajustes` y `llegadas`.
5. ¿Crea marcos cada vez? Entonces `prueba_140_dia`.
6. ¿Qué se mira en el juego? Como mucho 5 cosas en toda la versión.

### e.5 En el juego: `docs/notas-1.7.7/pruebas-juego.md` y `/alfa confirmar`

Hoy, de lo que se pide confirmar, 11 cosas: 3 «sí», 2 «no» y **6 sin ver** (`python -I tools/leer_juego.py` §5). Para la 1.7.7, **5** en `N.PorProbar`, cada una con «cómo verla»:

1. La pestaña Grupo sale al entrar a un grupo y recibe lo del grupo.
2. En una mazmorra, lo del grupo sigue llegando a su pestaña (bloqueo de mensajes).
3. Cerraste el recuadro y el ícono se fue con él (y en plena pelea, al acabar).
4. Los cuadritos de tu grupo se distinguen (lo dice Toxic, con una captura).
5. Las sondas de solo lectura del candidato K5 (`solo = true`, `callado = true`): ventanas reservadas, CVar de obsoletas, bloqueo de mensajes y de identidad dentro y fuera de una mazmorra, y los 9 colores de clase. Se guardan sin nombres para que `leer_juego.py` las lea.

---

## Problemas (proceso → síntoma → evidencia → impacto → solución actual y su límite → hipótesis de causa)

**P1. El banco no conoce el chat del juego**
- Proceso: probar en el banco una función que crea o cierra pestañas y reparte mensajes.
- Síntoma: toda llamada a `FCF_*`, `ChatTypeGroup` o `ChatFrameUtil` «funciona» y devuelve `nil`; no hay tope de 10; los mensajes no llegan a ninguna pestaña.
- Evidencia: el grep da 0 en las cinco piezas base; comodín en `api.lua:740-769` y `mock.lua:50-55`; ventanas planas en `api.lua:683-699`.
- Impacto: una prueba de pestañas pasaría en el banco y fallaría en el juego, y Toxic terminaría siendo el banco de pruebas.
- Solución actual y su límite: los filtros se prueban llamándolos a mano (`prueba_137_comodidades.lua:292-398`). Sirve para filtros, no para pestañas ni para el reparto.
- Hipótesis: Alfa solo vestía el chat (`src/Alfa_Comodidades/Chat.lua`: «nada se reemplaza»), nunca lo administró. Ningún archivo llama `FCF_OpenNewWindow`, `AddMessageGroup` ni `SetChatWindowName` (grep: solo el gancho de `Chat.lua:275`).

**P2. Cerrar una pestaña desde Alfa en combate deja el chat a medias**
- Proceso: salir del grupo en plena pelea con la «pestaña Grupo sola».
- Síntoma (previsto): aviso de acción bloqueada; la pestaña se esconde y la ventana no.
- Evidencia: `FCF_Close` (`Mainline/FloatingChatFrame.lua:1779-1780`: primero `HideUIPanel(frame)` y luego `Tab:Hide()`); `UIParentPanelManager.lua:854-861` y `:905-923`.
- Impacto: un mensaje rojo y un chat a medias, justo lo que la casa prohíbe (ventanas del juego en combate).
- Solución actual y su límite: `trampas.py` solo busca `ShowUIPanel(` (`:110`).
- Hipótesis: `HideUIPanel` pide `not InCombatLockdown() or issecure()`, y el código de Alfa nunca es seguro.

**P3. Con el bloqueo de mensajes, lo que Alfa haga leyendo el chat no corre**
- Proceso: armar una pestaña copiando mensajes con un filtro o un oyente de Alfa.
- Síntoma (previsto): pestaña vacía en mazmorras y encuentros.
- Evidencia: `ChatFrameFilters.lua:116`; `SecretInChatMessagingLockdown` en los `CHAT_MSG_*`. Alfa ya lo respeta al **enviar** (`Red.lua:163-174`).
- Impacto: justo en grupo, donde más se usa la pestaña Grupo, no funcionaría.
- Solución actual y su límite: no hay pestañas todavía.
- Hipótesis: en Forever el bloqueo de mensajes se prende dentro de instancias y encuentros (supuesto, a medir con K5).

**P4. Los cuadritos de 20 no se pueden juzgar en el banco**
- Proceso: probar que 20 o 40 casillas se distinguen.
- Síntoma: con la base del banco, 8 clases salen idénticas; una banda con clases solo existe dentro de una escena de rendimiento.
- Evidencia: `api.lua:30` y `:271-272`; `prueba_143_nucleo.lua:568-585`; `prueba_138_curacion.lua:166-169`; `prueba_172_casillas.lua:10-37`.
- Impacto: un cambio en los colores o en la forma de las casillas no se puede medir antes de que Toxic lo vea.
- Solución actual y su límite: cada escena de curación arma su propio mundo de 3 o 5 personas.
- Hipótesis: hasta hoy nadie pidió comparar casillas entre sí.

**P5. Con la identidad secreta, lo que distingue no puede salir de leer nombre, clase o rol**
- Proceso: pintar casillas distintas en una mazmorra.
- Síntoma (previsto): error «attempt to compare a secret…» si se compara o se calcula con el secreto.
- Evidencia: las marcas de `UnitDocumentation.lua`; los métodos de dibujo que aceptan secretos; `Color.lua:150-157`; errores de este tipo ya guardados del juego real (`leer_juego.py` §2).
- Impacto: casillas que en el mundo se distinguen y en la mazmorra fallan o se igualan.
- Solución actual y su límite: `porClase` pinta el color de la clase secreta sin leerlo. Pero el banco pinta ese caso de verde (`api.lua:275`), así que nada prueba que en el juego salga bien.
- Hipótesis: el banco nunca imitó `GetClassColor` con un secreto.

**P6. La prueba de hoy exige el comportamiento que Toxic llama error**
- Proceso: arreglar el pedido 3.
- Síntoma: al cambiar el código, se rompe `prueba_170_acciones.lua:333-355`.
- Evidencia: `prueba_170_acciones.lua:337` y `:345-352` (lo revisa con el botón de apuntar, `AlfaTargetButton`; el del objeto va igual por `Bt.Acoplar`); `Rastreador.lua:1981-1988`; `Botones.lua:311-319`.
- Impacto: si la prueba se «arregla» junto con el código, no hay prueba que falle primero.
- Solución actual y su límite: ninguna.
- Hipótesis: en la 1.7.0 se decidió «sin el recuadro, sueltos en su lugar de siempre» y Toxic ahora pide otra cosa.

**P7. Esconder el botón seguro en combate es una acción protegida**
- Proceso: cerrar el recuadro en plena pelea.
- Síntoma (previsto si se hace directo): `ADDON_ACTION_BLOCKED`.
- Evidencia: `Hide`/`SetShown` con IsProtectedFunction; `Botones.lua:509`; el detector de `mock.lua`.
- Impacto: o el ícono se queda hasta que acaba la pelea, o hace falta código seguro.
- Solución actual y su límite: todo cambio va por `N.FueraDeCombate`, así que en pelea el ícono se queda.
- Hipótesis: es la regla del juego, no un error de Alfa.

**P8. Lo que se pide confirmar en el juego se queda sin ver**
- Evidencia: `leer_juego.py` §5: 6 de 11 sin ver.
- Impacto: los supuestos nunca se cierran, y cada versión vuelve a suponer.
- Hipótesis: las cosas a confirmar dependen de lugares o momentos que Toxic no visita (desencantar, el plano de una mazmorra).

**P9. Hallazgo de paso: globales que solo existen con la CVar de obsoletas**
- Evidencia: `python -I deprecadas.py` → «definidas solo ahí: 353; nombradas por Alfa (fuera de comentarios): 20». En el chat, casi todas prueban primero `ChatFrameUtil` o `C_ChatInfo`; la excepción confirmada es `Co.Escribir` (`src/Alfa_Nucleo/Comandos.lua:249-253`), que solo usa `ChatFrame_OpenChat`.
- Impacto: si en Forever la CVar viene apagada, el clic en un comando de la lista de `/alfa` (`Comandos.lua:291, 398`) y en el buscador de Ajustes (`motor/Alfa/UI/Options.lua:2095`) no escribe nada. Supuesto: depende de esa CVar (a medir con K5).
- Hipótesis: `juego.py` no revisa globales sueltas.

---

## Candidatos (solo lo que no está hecho; verificado en el código)

Esfuerzo: S (horas), M (un día), L (varios). Riesgo para el jugador: bajo, medio o alto.

### K1. El banco imita el chat del juego
- **Para el jugador:** las pestañas que Alfa cree llegan probadas: no faltan, no se repiten, no dejan el chat a medias.
- **H:** el banco no tiene `FCF_*`, `ChatTypeGroup`, `ChatFrameUtil`, `HideUIPanel` ni el bloqueo de mensajes (grep: 0 en las 5 piezas base); todo es comodín (`api.lua:740-769`).
- **I:** sin esto, cualquier prueba del pedido 1 es de mentiras.
- **KPI:** piezas del chat del juego que el banco imita, de 9: abrir con tope y reservadas; cerrar con bloqueo en combate; grupos por ventana; `ChatTypeGroup` del juego; reparto de `CHAT_MSG_*`; configuración que sobrevive a `/reload`; bloqueo de mensajes (secretos y filtros que no corren); `ChatFrameUtil`; globales obsoletas solo con la CVar. **Base: 0 de 9. Meta: 9 de 9.**
- **Archivos:** `tools/banco/chat.lua` (nuevo, cargado por `run.py`; `ChatTypeGroup` sacado de `referencia/…/Shared/ChatTypeInfoConstants.lua`, como `fiel.lua` carga `Vector2D.lua`); ajustar `api.lua:678-699`.
- **Esfuerzo:** M. **Riesgo:** bajo (solo el banco; las escenas viejas siguen teniendo sus `ChatFrameN`).
- **Mapa/territorio:** el banco hoy es un mapa sin el territorio del chat; esto le dibuja las fronteras reales: tope, combate y bloqueo.
- **Primeros principios:** una pestaña es una ventana con grupos de mensajes que el juego guarda y reparte. Hay que imitar eso, no la piel.
- **Segundo orden:** al apagar las globales obsoletas por omisión saldrá a la luz `Co.Escribir` (P9) y quizá otras. Bien, pero puede tumbar escenas viejas: dejarlo detrás de `BANCO_DEPRECADAS` hasta medir la CVar.
- **Inversión:** lo que haría fallar la 1.7.7 es probar pestañas con un banco que dice a todo que sí. Esto lo evita.
- **Círculo de competencia:** dentro: lo que el código del juego en `referencia/` dice. Fuera: el número de reservadas y el valor de la CVar, que van a K5.

### K2. Una banda de verdad en el banco: 5 a 40, con clases, roles, colores reales y la cabecera que arma casillas
- **Para el jugador:** que los cuadritos se distingan se mide antes de que Toxic los vea.
- **H:** la base pinta 8 de 9 clases iguales (`api.lua:271-272`) y `UnitClass` siempre da guerrero (`:30`). Las piezas existen pero cada una en su escena (`prueba_143_nucleo.lua:568-585`, `prueba_138_curacion.lua:166-169`, `prueba_172_casillas.lua:10-37`).
- **I:** juntarlas da un mundo de banda reutilizable y una medida objetiva.
- **KPI:** escenas que dicen cuántos pares de casillas vecinas no tienen un rasgo que los distinga (además del nombre). **Base: 0** (sin medida; con los colores de la base, 28 de 36 pares de clases idénticos). **Meta: 2** (20 y 40), con el número que fije el diseño; por ejemplo 0 pares sin rasgo (hoy, con colores reales: 16 de 190 y 84 de 780 pares con la barra idéntica, `delta_clases.py`).
- **Archivos:** `tools/banco/banda.lua` (nuevo: `GetRaidRosterInfo`, `unit` por casilla, orden por grupo o clase, roles, líder, marcas); `api.lua:271-272` (los colores, medidos en el juego con K5); `tools/banco/prueba_177_cuadritos.lua`.
- **Esfuerzo:** M. **Riesgo:** bajo.
- **Mapa/territorio:** con colores falsos, el mapa dice «todos iguales» por culpa del mapa y no del territorio.
- **Primeros principios:** distinguir es que dos vecinos difieran en algo que se ve. Se cuenta, no se opina.
- **Segundo orden:** con un número, el diseño del área de los cuadritos puede comparar propuestas sin capturas a mano. También servirá para las 8 cabeceras de banda.
- **Inversión:** lo que haría fallar el pedido 2 es «arreglarlo» y que Toxic vuelva a decir «se ven iguales». La medida obliga a mostrar el antes y el después.
- **Círculo de competencia:** dentro: la geometría y el color. Fuera: lo que un ojo cansado distingue en 2 segundos, que lo decide Toxic con una captura.

### K3. El color de clase secreto, como en el juego
- **Para el jugador:** en mazmorras, las barras salen del color de su clase, y eso se prueba en el banco.
- **H:** `C_ClassColor.GetClassColor` del banco devuelve `nil` con una clase secreta (`api.lua:275`), así que `Color.lua:150-161` pinta verde (`:160-161`); el juego acepta secretos en esa función (AllowedWhenTainted, `ClassColorDocumentation.lua`).
- **I:** el banco y el juego pintan distinto justo en el caso difícil.
- **KPI:** caminos de pintura donde el banco y el juego pintan distinto con secretos. **Base: 1** (`porClase`). **Meta: 0.**
- **Archivos:** `tools/banco/api.lua:275`, para que devuelva un color con `r`, `g` y `b` secretos; revisar que `SetStatusBarColor` y `SetVertexColor` del banco acepten secretos sin hacer cuentas.
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa/territorio:** corrige un punto concreto donde el mapa miente.
- **Primeros principios:** el juego deja *pasar* un secreto, no *leerlo*. El banco debe hacer lo mismo.
- **Segundo orden:** alguna escena vieja que esperaba verde con secretos (`prueba_138_curacion` `:262`) puede cambiar: revisarla.
- **Inversión:** sin esto, un cambio que rompa el color en mazmorras pasa el banco.
- **Círculo de competencia:** dentro: la documentación. Fuera: si los campos del color vuelven secretos o normales, que se mide con K5.

### K4. Guardián: globales que solo existen con la CVar de obsoletas
- **Para el jugador:** los botones que escriben en el chat siguen sirviendo aunque Forever apague lo obsoleto.
- **H:** `tools/juego.py` solo revisa eventos y `C_X.Y` (su cabecera, `:1-20`). Alfa nombra 20 globales que el juego solo define en `Blizzard_Deprecated*` (`deprecadas_salida.txt`). `Co.Escribir` (`Comandos.lua:249-253`) no tiene plan A.
- **I:** la función de pestañas tentará a usar `ChatFrame_AddMessageGroup` o `NUM_CHAT_WINDOWS`.
- **KPI:** globales obsoletas usadas sin probar antes lo nuevo. **Base: al menos 1** confirmada (las otras 19, por revisar una por una; varias pueden existir también del lado C). **Meta: 0 nuevas**; las de antes, aceptadas con su razón.
- **Archivos:** `tools/juego.py` (o `tools/obsoletas.py` en `g_claves`); su `.json` de aceptadas; `src/Alfa_Nucleo/Comandos.lua:251` (probar `ChatFrameUtil.OpenChat` primero).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa/territorio:** `juego.py` revisa un mapa sin la capa de «solo con la CVar».
- **Primeros principios:** algo que existe solo si una CVar está prendida no es parte segura del juego.
- **Segundo orden:** obliga a decidir, para cada uno de los 20, si hay plan A. Es trabajo, pero se hace una sola vez.
- **Inversión:** evita el error silencioso de «el botón no hace nada».
- **Círculo de competencia:** si la CVar viene prendida en Forever, lo dice K5; este guardián vale igual.

### K5. Sondas de solo lectura en el juego para lo que el banco no sabe
- **Para el jugador:** nada visible (corren solas, fuera de combate). Sirven para que Alfa no adivine.
- **H:** Alfa no usa `GetNumReservedChatWindows`, `ShouldUnitIdentityBeSecret`, `IsAddOnRestrictionActive` ni `GetCVarBool("loadDeprecationFallbacks")` (grep: 0). `InChatMessagingLockdown` sí la usa, pero no la anota. La configuración de `Config.wtf` no trae esa CVar (grep sin resultados), así que está en su valor de fábrica, que no conocemos.
- **I:** cinco datos cierran cinco supuestos de esta área.
- **KPI:** datos del juego medidos, de 5: ventanas reservadas; CVar de obsoletas; bloqueo de mensajes y restricción de tipo Chat dentro y fuera de una mazmorra; identidad secreta de `party1` dentro y fuera; los 9 colores de clase. **Base: 0 de 5. Meta: 5 de 5** tras una sesión de juego.
- **Archivos:** `src/Alfa_Nucleo/` (las sondas, con `N.PorProbar{ solo = true, callado = true }` y `N.Probado`); `tools/leer_juego.py` (leerlas, sin nombres).
- **Esfuerzo:** S. **Riesgo:** bajo (solo leen, fuera de combate, como las sondas de la 1.5.7 y la 1.7.0).
- **Mapa/territorio:** es la forma de traer el territorio al mapa.
- **Primeros principios:** lo que no se mide se supone, y lo supuesto ya falló antes (la 1.5.5 y la 1.5.6 nunca corrieron en el juego).
- **Segundo orden:** con los colores reales, K2 deja de usar los clásicos supuestos. Con la CVar medida, K4 sabe si P9 es grave.
- **Inversión:** sin esto, la pestaña podría fallar solo en mazmorras y nadie lo sabría hasta que Toxic lo reporte.
- **Círculo de competencia:** es la herramienta para saber dónde termina lo que sabemos.

### K6. La prueba del ícono, que falla primero
- **Para el jugador:** el arreglo del pedido 3 no vuelve a romperse.
- **H:** `prueba_170_acciones.lua:333-355` exige que, cerrado el recuadro, los botones queden sueltos y a la vista (`:337`, con el botón de apuntar `AlfaTargetButton`; el del objeto va igual por `Bt.Acoplar`) y que en la pelea se queden (`:345-352`). Nadie cierra en combate ni con la × (grep: solo `:335`).
- **I:** es la primera tarea de la 1.7.7 en esta área.
- **KPI:** pasos del banco que exigen el comportamiento reportado como error. **Base: 1. Meta: 0.** Además, la prueba nueva falla con HEAD (`tools/falla_antes.py`): **1 de 1.**
- **Archivos:** `tools/banco/prueba_170_acciones.lua:333-355`; `tools/banco/prueba_177_icono.lua` (nuevo).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa/territorio:** la prueba retrataba lo que se decidió en la 1.7.0, no lo que Toxic vive ahora.
- **Primeros principios:** una prueba fija la intención; si la intención cambió, la prueba cambia primero.
- **Segundo orden:** al decidir qué pasa en pelea, se decide también para la piedra, el blanco y el raro, que van en la misma fila: la prueba debe cubrir los cuatro.
- **Inversión:** si el código y la prueba se cambian juntos, no queda prueba de que el error existía.
- **Círculo de competencia:** el banco sabe lo protegido. La tecla sobre un botón escondido, solo el juego.

### K7. Trampa: `HideUIPanel` y `FCF_Close` desde Alfa
- **Para el jugador:** nunca ver «acción bloqueada» por una pestaña que Alfa quiso cerrar en pelea.
- **H:** `trampas.py` solo busca `ShowUIPanel(` (`:16, 110, 218`). `FCF_Close` usa `HideUIPanel` (`:1779`), que se niega en combate (`UIParentPanelManager.lua:854-861, 905-923`). Hoy Alfa no llama a ninguna de las dos (grep: 0).
- **I:** el riesgo entra con el pedido 1; el guardián debe llegar antes que el código.
- **KPI:** llamadas a `HideUIPanel(` o `FCF_Close(` en `src/` sin `N.FueraDeCombate` ni `-- trampa: ok`. **Base: 0** (no hay código). **Meta: 0**, con el guardián puesto antes de escribir la función.
- **Archivos:** `tools/trampas.py` y su `.json`.
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa/territorio:** la trampa conocida es `ShowUIPanel`; su gemela `HideUIPanel` no estaba en el mapa.
- **Primeros principios:** abrir y cerrar paneles del juego, desde un addon y en combate, es lo mismo.
- **Segundo orden:** puede marcar usos legítimos fuera de combate. La marca `-- trampa: ok` los deja pasar con su razón.
- **Inversión:** previene P2 antes de que exista.
- **Círculo de competencia:** dentro: el código de `referencia/`.

### K8. Lo que se mira en el juego, corto y alcanzable
- **Para el jugador (Toxic):** una lista de 5 cosas que de verdad va a ver jugando, con «cómo verla».
- **H:** de 11 cosas pedidas hoy, 6 siguen sin verse y 2 salieron «no» (`leer_juego.py` §5). `N.PorProbar` admite 5 a la vista.
- **I:** pedir menos y más a la mano cierra más supuestos.
- **KPI:** de las 5 de la 1.7.7, vistas tras la primera sesión. **Base: hoy 3 de 11 confirmadas «sí».** **Meta: 4 de 5 vistas.**
- **Archivos:** `docs/notas-1.7.7/pruebas-juego.md`; los `N.PorProbar` de las funciones nuevas.
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa/territorio:** el banco es el mapa y la sesión de Toxic es el territorio: hay que pedirle poco y concreto.
- **Primeros principios:** algo que no se puede ver jugando normal no es una prueba, es un deseo.
- **Segundo orden:** si una de las 5 exige una mazmorra (el bloqueo de mensajes), hay que decírselo antes para que la busque.
- **Inversión:** una lista larga se queda sin ver, como hoy.
- **Círculo de competencia:** reconoce que lo visual y lo de las mazmorras solo lo sabe Toxic.

### K9. «Déjalo como estaba» del chat, comprobado
- **Para el jugador:** si apagas las pestañas de Alfa, tu chat queda exactamente como lo tenías.
- **H:** lo que crea `FCF_OpenNewWindow` queda guardado por el juego (nombre, grupos, si se ve, acople: R6) y no se va aunque se quite Alfa. Hoy no existe la función ni su prueba.
- **I:** es el riesgo más «invasivo» de la versión: tocar la configuración del jugador.
- **KPI:** escenarios donde la foto del chat antes de prender y después de apagar es idéntica, de 4: crear y quitar; `/reload` en medio; el jugador renombró la pestaña; 10 ventanas llenas. **Base: 0 de 4** (no existe). **Meta: 4 de 4.**
- **Archivos:** el módulo de pestañas (por ejemplo `src/Alfa_Comodidades/Pestanas.lua`), que anota en `N.Datos("comodidades")` lo que creó (id y nombre); `prueba_177_pestanas.lua`.
- **Esfuerzo:** S, una vez hecho K1. **Riesgo:** medio (toca la configuración del jugador).
- **Mapa/territorio:** Alfa solo puede deshacer lo que anotó; si el jugador cambió algo a mano, ese es otro territorio.
- **Primeros principios:** quitar solo lo que Alfa puso y nunca lo que el jugador tenía.
- **Segundo orden:** con la pestaña Grupo, General puede dejar de mostrar lo del grupo (si así lo decide Toxic). Al deshacer, hay que devolverle esos grupos.
- **Inversión:** lo peor sería borrarle a Toxic una pestaña suya que se llame igual.
- **Círculo de competencia:** la persistencia real (si sobrevive a cerrar el juego y a la sincronización del servidor) solo se ve en el juego (supuesto).

---

## Opciones

### Pedido 3: el ícono y la × del recuadro

| Opción | Qué es | A favor | En contra | Riesgo | Cómo se prueba |
|---|---|---|---|---|---|
| **O1. Esperar a la calma** (recomendada) | La × esconde el recuadro al instante y los botones por `N.FueraDeCombate`: fuera de pelea, al momento; en pelea, al acabar. Con `qol.buttonDock = false`, sueltos como hoy | Simple; el mismo patrón de todo `Botones.lua`; sin código seguro nuevo; cero bloqueos | En pelea el ícono se queda unos segundos de más | Bajo | Banco: el detector de `mock.lua` y `prueba_177_icono` con `pelear()`. Juego: cerrar peleando |
| O2. Una × segura | La × es un botón `SecureHandlerClickTemplate`, hijo de UIParent puesto encima del recuadro, con un fragmento que esconde los botones por `GetFrameRef` | Esconde al instante, también en pelea | Código seguro nuevo que el banco no puede probar. Si la × fuera hija del recuadro, el recuadro entero quedaría protegido (`mock.lua` `heredar`) y ya no podría esconderse ni moverse en pelea (`ui.combat=hide`) | Alto | Solo en el juego |
| O3. Controlador de estado | `RegisterStateDriver` sobre el botón | Nativo | No existe una condición de macro que diga «el recuadro se ve», y cambiar atributos en pelea está bloqueado | Alto (no sirve) | — |
| O4. Alfa en 0 | En pelea se deja invisible | Inmediato | Sigue tomando el clic: una pared invisible (`raton.lua`). Va contra la regla de la casa | Alto (descartada) | `RATON_LIMPIO` la atrapa |

### Pedido 1: cómo se arma la pestaña

| Opción | Qué es | A favor | En contra | Riesgo |
|---|---|---|---|---|
| **A. Pestañas del juego** (recomendada) | `FCF_OpenNewWindow(nombre, true)` y luego `AddMessageGroup` de los grupos elegidos, con tu clic y fuera de combate | El juego reparte los mensajes, también con el bloqueo; no hay código de Alfa por cada mensaje | Se queda guardada aunque se quite Alfa (por eso «Déjalo como estaba», K9); tope de 10; posible contaminación del acople (supuesto) | Medio |
| B. Ventana propia de Alfa que copia mensajes | Un oyente de `CHAT_MSG_*` que escribe en su propia ventana | Todo bajo control de Alfa | Con el bloqueo, el texto llega secreto; duplica el chat; más trabajo por mensaje; choca con «nada invasiva» | Alto |
| **C. La pestaña Grupo se crea una vez y no se cierra sola** (recomendada como parte de A) | Se crea la primera vez que entras a un grupo (fuera de combate) y se queda; vacía cuando vas solo; «Quitar» a mano | Nada de abrir y cerrar en pelea (evita P2); menos movimiento | Toxic dijo «al estar en grupo»: hay que preguntarle si le sirve que se quede | Bajo |

---

## Dudas para Toxic

1. Si cierras el recuadro con la × **en plena pelea**, ¿está bien que el ícono se vaya al terminar la pelea, unos segundos después, y no al instante?
2. Cuando el recuadro se esconde **solo** en la pelea (el ajuste «Ocultar en combate»), ¿el ícono también se va? Hoy se queda a propósito, porque ahí es donde lo usas.
3. Con el recuadro cerrado, ¿la tecla del objeto debe seguir sirviendo aunque no se vea el ícono?
4. Pestaña «Grupo»: al salir del grupo, ¿se quita o se queda vacía? ¿Y «General» deja de mostrar lo del grupo o lo sigue mostrando también?
5. ¿Qué pestañas quieres que ofrezca Alfa (Grupo, Hermandad, Susurros, Comercio…)? El juego permite 10 ventanas, contando General y el registro de combate.
6. Los cuadritos que ves, ¿son los de Alfa (Curación) o los del juego? En lo guardado no hay ningún ajuste de Curación, así que va con los valores de fábrica: prendida y ocultando los del juego.
7. Donde se ven iguales, ¿es en banda de 20 o más, o en grupo de 5? Es para fijar el caso de prueba.

---

## Supuestos (cómo verificar cada uno)

1. Las funciones de ventanas de chat (`GetChatWindowInfo`, `SetChatWindowName`, `AddChatWindowMessages`…) no están documentadas; suponemos que no tienen restricción. Verificar en el juego: crear una pestaña fuera de combate y luego entrar a una pelea.
2. No sabemos el valor de `loadDeprecationFallbacks` en Forever: no está en `Config.wtf`, así que va con su valor de fábrica. Se mide con K5.
3. No sabemos cuántas ventanas reserva Forever (el juego nombra la 3 como «Voz» en `FCF_SetWindowName`, `Mainline/FloatingChatFrame.lua:1003`): pueden ser 2 o 3. Se mide con K5.
4. Suponemos que en Forever el bloqueo de mensajes y la identidad secreta se prenden en mazmorras y encuentros, por las notas de Alfa y los errores guardados. Se mide con K5 dentro y fuera de una mazmorra.
5. Suponemos que una tecla `CLICK` sobre un botón seguro escondido sigue funcionando. Verificar en el juego.
6. Suponemos que los colores reales de clase en Forever son los clásicos de `prueba_138_curacion.lua:166-169`. Se mide con K5.
7. Suponemos que `C_ClassColor.GetClassColor(secreto)` devuelve un color que se puede usar (sus campos quizá secretos), porque la documentación dice AllowedWhenTainted. Verificar en una mazmorra.
8. Suponemos que crear pestañas desde Alfa (que contamina el estado del acople) no rompe nada visible. Verificar en el juego: abrir el Modo edición y guardar, y pelear con la pestaña abierta.
9. Suponemos que Toxic ve los cuadritos de Alfa: lo guardado no tiene sección `curacion`, así que valen los de fábrica (`activo = true`, `ocultarBlizzard = true`, `src/Alfa_Curacion/Marcos.lua:45-48`). Preguntar (duda 6).
10. Suponemos que el nombre de una pestaña creada en español se queda en español aunque el jugador cambie de idioma. Verificar en el juego.
11. Los 20 nombres de P9 pueden existir además del lado C del juego (no documentados); la lista es para revisar uno por uno, no son 20 errores.

---

## Recomendación

Antes de escribir una línea de los cuatro pedidos:

1. **K6 primero.** Reescribir `prueba_170_acciones.lua:333-355` y crear `prueba_177_icono.lua`, que debe fallar con HEAD. Para el ícono, **O1** (esconder fuera de combate; en pelea, al acabar), salvo que Toxic pida «al instante» (entonces O2, que solo se prueba en el juego).
2. **K1, K3 y K2.** Sin un chat del juego y una banda de verdad en el banco, las pruebas de pestañas y de cuadritos no prueban nada.
3. **Pestañas con la opción A + C:** grupos de mensajes del juego (nunca copiando mensajes), creadas con tu clic y fuera de combate; la pestaña Grupo se crea una vez y no se cierra en pelea; **K7** puesto antes del código y **K9** para deshacer solo lo de Alfa.
4. **K5** en la primera sesión de Toxic, para cerrar los supuestos 1 a 7, y **K4** para que nada nuevo dependa de lo obsoleto (y arreglar `Co.Escribir`).
5. **K8:** como mucho 5 cosas en `/alfa confirmar`, con «cómo verla».

Orden sugerido: K6 → K1 → K3 → K2 → K7 → K4 → K5 → K9 → K8.
