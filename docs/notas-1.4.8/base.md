# 1.4.8 — cliente, capa e interfaz en el Kit (coordinador)

Lo que hizo el coordinador antes de los seis paquetes, y lo que cada paquete tiene que saber.
Plan: `docs/PLAN-1.4.7-1.5.0.md` («1.4.8»). Base de la 1.4.7: `docs/notas-1.4.7/base.md`.

## Qué hay

- `motor/Alfa/Base/Capa.lua` (nuevo, `null` en `motor/BASE.json`): la capa propia **`AlfaCapa`** (`N.Capa`) y lo oculto, propios de Alfa.
- `motor/Alfa/Base/Cliente.lua` (nuevo, `null` en `motor/BASE.json`): **`N.Cliente`** (Cl), escrito de cero contra `referencia/` (nada copiado de `Compat.lua`).
- `Base.xml` carga `... Varios.lua, Capa.lua, Cliente.lua`. `Varios.lua` ya no tiene lo oculto.
- `Puente.lua`: el motor usa la capa, lo oculto, el mando, el arrastre y los sonidos de la base (tabla `CAPA`); ya no lee `ns.Hidden` ni el `AntesDeCargar` de lo oculto.
- `src/Alfa_Nucleo/Kit/Comun.lua` (nuevo, en `Alfa_Nucleo.toc` después de `Kit\Ventanas.lua`): lo que la interfaz usaba del motor.
- `K.Legible` acepta también `(r, g, b)`; `K.Raiz()` es `N.Capa`; Ventanas/Basicos usan `N.CerrarConEsc`, `N.ArrastreBloqueado`, `N.MandoActivo`.
- `motor/Alfa/UI/Options.lua`: **`N.Ventana`** (fachada; ver «Paquete F»).
- `tools/migrar.py`: sigue los alias de varios en una línea y tiene las tablas de la 1.4.8 (`CLIENTE`, `TEMA`, `ANIM`, `UI`, `VENTANA`, y en `MAPA` la capa). `python -I tools/migrar.py --tablas` las imprime.
- `tools/sin_polestar.py` publica esa tabla en `docs/SIN-POLESTAR-INVENTARIO.md` («Con qué se cambia (1.4.8)»).
- `src/Alfa_Nucleo/*` ya migrado (`migrar.py Alfa_Nucleo`): `N.Ventana`, `N.Cliente`, `N.MandoActivo`. Lo del Kit que sigue en `A.Theme` (Tokens, Estilos, Bando, Plantillas) es a propósito: el Kit envuelve el tema hasta que F lo pase.
- C65 hecha: `N.ObjetoListo(id, fn)`.

## N.Cliente (Cl) — firmas exactas

Todo da `nil`/`false`/`0` sin la función del juego y con un valor secreto (nunca truena). Mismas respuestas que `Compat` (lo compara `prueba_148_cliente.lua`).

| Cl | Da | Era |
|---|---|---|
| `MisionesDelDiario()` | `{ qid, ... }` en orden, sin encabezados ni ocultas | `GetLogQuests` |
| `ListaParaEntregar(q)` | bool (en el diario y `ReadyForTurnIn`/`IsComplete`) | `IsQuestReadyForTurnIn` |
| `EnMision(q)`, `MisionHecha(q)`, `MisionFallida(q)` | bool | `IsOnQuest`, `IsQuestCompleted`, `IsQuestFailed` |
| `Trivial(nivelMision, nivel)` | bool (rango del juego; si no, el gris clásico) | `IsQuestTrivial` |
| `NivelMision(q)`, `TituloMision(q)` | número/texto o nil | `GetQuestLevel`, `GetQuestTitle` |
| `ObjetivosMision(q)` | `{ { text, type, finished, numFulfilled, numRequired } }` o nil (suceso 0/0 → 1) | `GetQuestObjectives` |
| `EtiquetaObjetivo(texto)` | el nombre sin cuentas | `ObjectiveLabel` |
| `TopeDiario()` | número (40 si el juego no dice) | `GetLogCap` |
| `PedirMision(q)` | — (`QUEST_DATA_LOAD_RESULT`) | `RequestQuest` |
| `Jugador()` | `{ name, realm, guid, level, xp, xpMax, race, class, faction }` (claves de siempre) | `GetPlayerInfo` |
| `Faccion()` | `"Alliance"`/`"Horde"`/nil | `GetPlayerFaction` |
| `RangoOficio(lineaONombre)` | rango, tope o nil | `GetSkillRank` |
| `NombreOficio(linea)`, `OFICIOS` | texto o nil; `{ mining = 186, ... }` | `GetSkillLineName`, `SKILL_LINES` |
| `ConoceHechizo(id)`, `HechizoDelJugador(id)` | bool; true/false/nil | `IsSpellKnown`, `IsPlayerSpell` |
| `Reputacion(id)` | nivel, valor, mín, máx, nombre o nil | `GetFactionStanding` |
| `Hogar()`, `Dinero()`, `EnCombate()` | texto/nil, cobres (0), bool | `GetBindLocation`, `GetMoney`, `InCombat` |
| `MapaAMundo(mapa, x, y, marco)` | c, wx, wy o nil (`marco == "e"`: `Cl.MARCOS_ERA`) | `MapToWorld` |
| `MundoAMapa(c, wx, wy, mapa)` | x, y (0-100) o nil | `WorldToMap` |
| `PosicionJugador()`, `PosicionEnMapa()`, `PosicionUnidad(u)` | c, wx, wy / mapa, x, y | `GetPlayerWorldPosition`, `GetPlayerMapPosition`, `GetUnitMapPosition` |
| `ZonaUnidad(u)`, `Continente(mapa)` | mapa o nil | `GetUnitZone`, `GetContinentMap` |
| `NombreMapa(mapa)` | el del juego, si no `Cl.NombreMapaRespaldo` | `MapName` |
| `NombreMapaJuego(mapa)`, `NombreArea(area)` | solo el del juego | `GetMapName`, `GetAreaName` |
| `Orientacion()`, `PuedeAbrirMapa()`, `AbrirMapa(mapa)` | número/nil; bool (nunca con mando ni en combate) | `GetPlayerFacing`, `CanOpenWorldMap`, `OpenWorldMap` |
| `EnInstancia()`, `MapaInstancia()`, `EnVuelo()` | dentro, tipo; id o nil; bool | `IsInInstance`, `GetInstanceMapID`, `IsOnTaxi` |
| **`PedirObjeto(id, fn)`** | true si ya estaba (fn corre al momento); si no lo pide y da false; `fn(id, bien)` una vez con el primero de `GET_ITEM_INFO_RECEIVED`/`ITEM_DATA_LOAD_RESULT` | `RequestItem` (sin fn) |
| `NombreObjeto`, `CalidadObjeto`, `CuantosObjetos(id, conBanco)`, `EnlaceObjeto`, `IconoObjeto`, `ObjetoUsable` | | `GetItemName`, `GetItemQuality`, `GetItemCount`, `ItemLink`, `ItemIcon`, `ItemUsable` |
| `IconoHechizo`, `EnlaceHechizo`, `RecargaHechizo(id)` (inicio, dur; 0, 0), `PedirHechizo` | | `SpellIcon`, `SpellLink`, `GetSpellCooldown`, `RequestSpell` |
| `NombreCompleto(u)` | «Ana Pérez», «Ana»; nil; false si secreto | `UnitFullName` |
| `NombreRemitente(s)`, `RemitenteEs(s, u)`, `SoyYo(s)` | | `SenderName`, `SenderIsUnit`, `SenderIsMe` |
| `IdPnj(guidOUnidad)` | id o nil (acepta GUID o unidad; nil = "npc") | `GetNpcID` |
| `Ahora()` | `GetServerTime()` | `Now` |
| `Secreto(v)`, `Legible(v)`, `HayAddon(n)`, `Mayus()`, `Soporta(que)` | | `IsSecret`, `Readable`, `AddOnPresent`, `IsShiftKeyDown`, `Supports` |
| `N.ObjetoListo(id, fn)` | = `Cl.PedirObjeto(id, fn)` (C65) | — |

Sin equivalente todavía (se quedan en `Compat`): `QuestTimers`, `QuestTimerRunning`, `AskAbandonQuest`, `ShareQuest`, `GetOfferedQuests`, `GetActiveQuests`, `GossipHasChat`, `ItemTipColor`, `ItemQualityHex`, `GetItemCooldown`, `GetZoneText`, `IsIndoors`, `GetCurrentTaxiNode`, `GetPlayerUnitPosition`, `CanMerchantRepair`, `IsAreaExploredAt`, `GetAchievement`. Si un paquete los necesita, que los escriba en su módulo contra `referencia/` (o pida que entren a `Cliente.lua`).

## Capa y lo oculto (`Capa.lua`)

`N.Capa` (= `AlfaCapa`), `N.Oculto()`, `N.Ocultar(si)`, `N.OcultoConFlecha()`, `N.OcultarConFlecha(si)`, `N.FlechaOculta()`, `N.CerrarConEsc(nombre)`, `N.MandoActivo()`, `N.MarcoBajo(tipo, nombre, padre, plantilla)`, `N.ArrastreBloqueado()`; solo B: `B.AlternarOculto()`, `B.GuiaVisible()`, `B.SonidoDelMotor(...)`, `B.GuiaAbierta` (la pone el puente).

- Lo guardado es el de siempre: `AlfaCharDB.hidden`, `AlfaCharDB.hideKeepsArrow` (se leen en `B.AntesDeCargar`, sin avisar).
- Avisos: `ALFA_HIDDEN(oculto)` y `GUIDE_SHOWN(visible)` como antes.
- `ns.UIParent`, `ns.Hidden/SetHidden/ToggleHidden/HideKeepsArrow/SetHideKeepsArrow/ArrowHidden/CloseOnEscape/GamepadUI/CreateFrameUnder/DragLocked/PlaySound/PlaySoundFile/GuideShown` son los de la base (Puente, tabla `CAPA`). La capa vieja del motor (`AlfaUIParent`) queda vacía.
- **Banco:** `Alfa.Hidden = function() return false end` (lo pone `PRUEBA_ENTRAR`) ya no manda sobre `N.Oculto()`. Una prueba que necesite a Alfa oculto usa `N.Ocultar(true)` y lo devuelve al final (así quedaron `prueba_147_base.lua` y `prueba_138_oficios.lua`). Las pruebas que buscaban `AlfaUIParent` buscan `AlfaCapa` (`prueba_botones`, `prueba_letras`, `raton.lua`, `prueba_140_*`, `prueba_143_nucleo`).

## Kit (`Kit/Comun.lua`, `Tokens.lua`)

`K.Color` (ya estaba; acepta nombres del tema), `K.ColorClase(archivo)` → r, g, b | nil, `K.Acento()` → r, g, b, `K.Legible(r, g, b)` → r, g, b (y `K.Legible(c, fondos, minimo)` como siempre), `K.Letra(rol)` → archivo, tamaño, banderas / `K.Letra(fs, rol)` → fs (roles del aspecto: `body`, `title`...; no son los de `K.Fuente`), `K.PonerCara(fs, archivo, tam, banderas)`, `K.Contorno(fs, si)`, `K.Medio(nombre)`, `K.Pixel(region)`, `K.AlCambiarEstilo(fn)`, `K.MarcoBajo` (= `N.MarcoBajo`), `K.CerrarConEsc` (= `N.CerrarConEsc`), `K.Animar(obj, que, desde, hasta, seg, curva, alTerminar)` (que: `alpha`, `width`, `height`, `scale`; propio, un solo OnUpdate; con `ui.reduceMotion` lo que se mueve salta y la opacidad dura la mitad), `K.PararAnimacion(obj, que)`, `K.Animando(obj, que)`, `K.RAPIDO`, `K.ANIM = { rapido, base, lento }`, `K.Copiar(titulo, texto, { pista | hint, icono })` → la ventanita (`AlfaCopiar`, una sola, Esc la cierra). Hoy `K.ColorClase/Acento/Letra/Medio/AlCambiarEstilo` envuelven al tema del motor en un solo lugar (con respaldo propio si no está); F los deja sin tema.

## N.Ventana (`Options.lua`)

`N.Ventana` **es** la tabla de la ventana (`O`, la misma que el motor ve como `ns.UI.Options`), con nombres de Alfa: `Abrir(pagina)`, `Cerrar()`, `Abierta()`, `Marco()`, `Seleccionar(pagina, pestana)`, `Buscar(texto)`, `PaginasDe(seccion)`, `ControlDe(clave)`, `Repintar()`, `MenuAlfa(ancla, op, volver)`, `MenuItems(ancla, op)`, `SeccionDe(pagina)`, `EtiquetaDePagina(p)`. Lo que no tiene nombre de Alfa (`O.frame`, `O.Views`, `O.Rows`, `O.Estructura`...) se lee igual por ahora. La ventana ya se arma al abrirla la primera vez (`build()` en `Abrir`).

### Paquete F: lo que falta en `motor/Alfa/UI/Options.lua`

1. Dibujarla con el Kit (hoy `W.Shell`, `W.Text`, `W.Button`, `Theme.*`, `Anim`): sin `ns.Widgets`/`ns.Theme`/`ns.Anim`.
2. Dar nombre de Alfa a lo que los módulos todavía leen de `O` (sale en `migrar.py` como pendiente de `N.Ventana`: `frame`, `Views`, `Rows`, `Estructura`, `ultimaVista`...), y entonces cortar el `O` público.
3. `K.ColorClase/Acento/Letra/Medio/AlCambiarEstilo/PonerCara/Contorno/Legible(r,g,b)/Pixel` sin `A.Theme` (mover lo que haga falta de `Theme.lua` al Kit, escrito por Alfa). Nombres del tema sin pareja en el Kit todavía (los usa `src/`): `Theme.Retoque`, `Refresh`, `Wash`, `Border`, `Skin`, `SCHEMES`, `ESTILOS_CASA`, `Contrast`, `Luminance`, `Escalon`, `EstiloKey`, `FontKey`, `TextScale`, `ScriptFont`, `RetextLater`, `Clase`; de los Widgets: `ScrollTo`, `SHELL`, `ShellBody`, `TOP`, `Text`, `Tex`, `Button`, `IconButton`, `Tooltip`, `HideTooltip`, `SetButtonText`, `Fill`, `Color`.
4. Lo de la interfaz del motor que piden los módulos y no es la ventana (`UI.GuideLabel`, `UI.StepSummary`, `UI.LevelRange`, `UI.ZoneArt`, `UI.ClassCard`...): o va al Kit o queda para la 1.5.0 con el motor de guías.

## migrar.py (1.4.8)

`python -I tools/migrar.py --ver <tus carpetas>` primero, luego sin `--ver`. Cambia solo lo que es un nombre con la misma firma:

- `A.Compat.X` → `N.Cliente.Y` (o `Cl.Y` si el archivo tiene `local Cl = N.Cliente`); la guarda `A.Compat and A.Compat.X` queda `N.Cliente.Y`.
- Alias de una tabla: `local C = A.Compat`, `local C = A and A.Compat`, `local Cp = M.Motor("Compat")`, `local Q, C = A.QuestDB, A.Compat`, `local function CP() return M.Motor("Compat") end` y `local Cp = CP()`: si TODO lo que se usa de él tiene nombre nuevo, el alias pasa a `N.Cliente` (o `N.Kit`) y sus usos se renombran. Si no, dice por qué (`sin nombre nuevo: QuestTimers`, `se pasa entero`, `el nombre C también es otra cosa en este archivo`): eso va a mano.
- `A.Theme.X` → `K.Y`, `A.Anim.To/Stop/IsRunning/FAST` → `K.Animar/PararAnimacion/Animando/RAPIDO` (no en `src/Alfa_Nucleo/Kit`).
- `A.UI.ShowCopy` → `K.Copiar`, `A.UI.ShowOptions` → `N.Ventana.Abrir`, `A.UI and A.UI.Options` / `A.UI.Options` / `UI.Options` → `N.Ventana` (siempre: la fachada deja leer lo demás), y en esos alias `O.Select` → `O.Seleccionar`, `O.Search` → `O.Buscar`, `O.PagesOf` → `O.PaginasDe`, `O.RefreshNav` → `O.Repintar`, `O.SectionOf` → `O.SeccionDe`, `O.PageLabel` → `O.EtiquetaDePagina`.
- La capa: `A.UIParent` → `N.Capa`, `A.GamepadUI` → `N.MandoActivo`, `A.DragLocked` → `N.ArrastreBloqueado`, `A.CloseOnEscape` → `N.CerrarConEsc`, `A.CreateFrameUnder` → `N.MarcoBajo`, `A.ArrowHidden` → `N.FlechaOculta`.
- Alias del motor de varios en una línea (`local N, A, L = M.N, M.A, M.L`): se siguen, y si `A` ya no se usa se quita solo de esa línea.
- `N.` solo si el archivo define `N` antes del primer cambio; si no, `AlfaNucleo.`.
- `--motor` (F): además del núcleo, `ns.Compat.X` → `B.Cliente.Y` y la capa → `B.*`.

Revisa a mano lo que cambia de forma (no de nombre): `Compat.UnitFullName` con secreto da `false` igual que antes; `Cl.IdPnj` acepta además un GUID; `UI.ShowCopy(..., { hint, icon })` → `K.Copiar` lee `hint`/`icon` (o `pista`/`icono`); `iconColor` no (el ícono va en el acento).

## El puente todavía lee del motor (se va con él)

`GuideWindowOn` (lo que va con la guía), `MapFrames.era` (los marcos de la época clásica, para `Cl.MapaAMundo(..., "e")`, `Alfa_Mundo/Datos.lua`) y `Codex.Zone` (respaldo de `Cl.NombreMapa`). Por nombre (`delMotor` en `Puente.lua`): no se cuentan como usos en `sin_polestar.py`, pero son ataduras; la 1.4.9 (mapas propios) y la 1.5.0 las quitan.

## Medidas

- POLESTAR: 7086 → **7048** (aceptado en `tools/sin_polestar.json` por el coordinador). Bajan: src Compatibilidad 968 → 962, src Interfaz 769 → 742, src Núcleo 109 → 108, motor Núcleo 318 → 315, motor Navegación 176 → 175. Nada sube.
- Fábrica sin cambios (926 rutas).
- `migrar.py --ver src` hoy: ~880 cambios automáticos en todos los módulos (los paquetes los corren en lo suyo).

## Pruebas

- `tools/banco/prueba_148_cliente.lua`: cada `Cl.*` contra el banco y contra `Compat` con las mismas respuestas del juego, secretos, carga de objetos (dos que esperan, dos eventos, uno que ya estaba, uno que no llegó), apellidos, sin el juego (cliente viejo).
- `tools/banco/prueba_148_kit.lua`: API nueva, `AlfaCapa` (Kit y motor), ocultar con y sin «la flecha se queda» (la flecha del motor de verdad), lo guardado, Esc con Alfa oculto y con la interfaz de mando, `K.MarcoBajo` (se crea sin padre), arrastre bloqueado, colores/letra/texturas, `K.Animar` (y «Menos movimiento»), `K.Copiar`, `N.Ventana`.
- Las dos fallan con HEAD (`tools/falla_antes.py`).
