# Alfa sin Polestar: inventario (fase 1)

Lo arma `python -I tools/sin_polestar.py` (no se edita a mano). Plan: `docs/PLAN-SIN-POLESTAR.md`.
Es un conteo por texto: sirve para ver cuánto falta de una versión a otra, no como lista exacta.

## Resumen

| Qué | Cuántos |
|---|---:|
| Usos del motor desde `src/` (`A.*`, `Alfa.*` y sus alias) | 340 |
| Usos del motor (`ns.*`) desde los archivos propios de `motor/` | 1604 |
| Parches a archivos de Polestar (`tools/parches.py`: PARCHES + AGREGADOS) | 193 + 3 |
| Archivos de `motor/` que reescriben uno de Polestar | 16 |
| Archivos de `motor/` nuevos de Alfa (pero cargados dentro del motor) | 26 |
| **Total (lo que `prueba.py` dice como «POLESTAR: N usos»)** | **2156** |

## Desde `src/`, por parte del motor

| Parte | Usos |
|---|---:|
| Datos | 209 |
| Navegación | 54 |
| Motor de guías | 28 |
| Núcleo del motor (eventos, ajustes, tiempos, comandos) | 18 |
| Comodidades del motor | 13 |
| Equipo | 13 |
| Mapas | 3 |
| Interfaz del motor | 2 |

## Desde `src/`, por módulo

| Módulo | Usos | Lo que más usa |
|---|---:|---|
| Alfa_Rutas | 340 | Codex 105, QuestDB 31, Nav 27, Pins 27, Lookup 25 |

## Desde `src/`, por función usada

Agrupado por parte; `Parte` sola = la tabla o el espacio entero (sin función).

### Datos

| Función | Usos | Módulos |
|---|---:|---|
| `Codex.Quest` | 32 | Alfa_Rutas |
| `Codex.IsLoaded` | 30 | Alfa_Rutas |
| `Codex` | 18 | Alfa_Rutas |
| `Codex.Npc` | 8 | Alfa_Rutas |
| `Codex.Item` | 4 | Alfa_Rutas |
| `Codex.Object` | 4 | Alfa_Rutas |
| `Codex.Name` | 3 | Alfa_Rutas |
| `Codex.Load` | 2 | Alfa_Rutas |
| `Codex.NeedGroup` | 2 | Alfa_Rutas |
| `Codex.Each` | 1 | Alfa_Rutas |
| `Codex.WithRole` | 1 | Alfa_Rutas |
| `QuestDB.IsLoaded` | 10 | Alfa_Rutas |
| `QuestDB` | 6 | Alfa_Rutas |
| `QuestDB.GetQuest` | 4 | Alfa_Rutas |
| `QuestDB.QuestRecord` | 4 | Alfa_Rutas |
| `QuestDB.EachSpawn` | 2 | Alfa_Rutas |
| `QuestDB.F` | 2 | Alfa_Rutas |
| `QuestDB.TimeLimit` | 2 | Alfa_Rutas |
| `QuestDB.Each` | 1 | Alfa_Rutas |
| `Lookup.Nearest` | 7 | Alfa_Rutas |
| `Lookup.BestSource` | 4 | Alfa_Rutas |
| `Lookup.Sources` | 4 | Alfa_Rutas |
| `Lookup` | 2 | Alfa_Rutas |
| `Lookup.ProfessionName` | 2 | Alfa_Rutas |
| `Lookup.QuestEnd` | 2 | Alfa_Rutas |
| `Lookup.QuestFor` | 2 | Alfa_Rutas |
| `Lookup.SpawnZ` | 2 | Alfa_Rutas |
| `Dungeons` | 6 | Alfa_Rutas |
| `Dungeons.Get` | 3 | Alfa_Rutas |
| `Dungeons.List` | 3 | Alfa_Rutas |
| `Dungeons.Entrance` | 2 | Alfa_Rutas |
| `Dungeons.Load` | 2 | Alfa_Rutas |
| `Dungeons.PlanStops` | 2 | Alfa_Rutas |
| `Dungeons.Quests` | 2 | Alfa_Rutas |
| `Dungeons.f` | 1 | Alfa_Rutas |
| `Dungeons.map` | 1 | Alfa_Rutas |
| `Dungeons.x` | 1 | Alfa_Rutas |
| `Dungeons.y` | 1 | Alfa_Rutas |
| `Search.Query` | 4 | Alfa_Rutas |
| `Search` | 3 | Alfa_Rutas |
| `Search.Fold` | 2 | Alfa_Rutas |
| `Search.place` | 2 | Alfa_Rutas |
| `Search.seg` | 2 | Alfa_Rutas |
| `Search.find` | 1 | Alfa_Rutas |
| `Search.por` | 1 | Alfa_Rutas |
| `ItemDB` | 3 | Alfa_Rutas |
| `ItemDB.Get` | 2 | Alfa_Rutas |
| `ItemDB.ItemName` | 2 | Alfa_Rutas |
| `ItemDB.Quest` | 2 | Alfa_Rutas |

### Navegación

| Función | Usos | Módulos |
|---|---:|---|
| `Nav` | 8 | Alfa_Rutas |
| `Nav.GetTravelData` | 4 | Alfa_Rutas |
| `Nav.travel` | 4 | Alfa_Rutas |
| `Nav.Fits` | 2 | Alfa_Rutas |
| `Nav.GetMode` | 2 | Alfa_Rutas |
| `Nav.ResetArrowPosition` | 2 | Alfa_Rutas |
| `Nav.Find` | 1 | Alfa_Rutas |
| `Nav.Go` | 1 | Alfa_Rutas |
| `Nav.KINDS` | 1 | Alfa_Rutas |
| `Nav.arrow` | 1 | Alfa_Rutas |
| `Nav.nearby` | 1 | Alfa_Rutas |
| `Pins.ClearLayer` | 10 | Alfa_Rutas |
| `Pins.SetLayer` | 10 | Alfa_Rutas |
| `Pins` | 7 | Alfa_Rutas |

### Motor de guías

| Función | Usos | Módulos |
|---|---:|---|
| `Levels` | 6 | Alfa_Rutas |
| `Levels.MobXP` | 4 | Alfa_Rutas |
| `Levels.Share` | 4 | Alfa_Rutas |
| `Levels.LEVEL_XP` | 3 | Alfa_Rutas |
| `Levels.MAX_LEVEL` | 1 | Alfa_Rutas |
| `Guides.Get` | 4 | Alfa_Rutas |
| `Guides` | 3 | Alfa_Rutas |
| `Guides.CandidateMatches` | 2 | Alfa_Rutas |
| `Guides.Matches` | 1 | Alfa_Rutas |

### Núcleo del motor (eventos, ajustes, tiempos, comandos)

| Función | Usos | Módulos |
|---|---:|---|
| `L` | 9 | Alfa_Rutas |
| `Party.Members` | 4 | Alfa_Rutas |
| `Party` | 1 | Alfa_Rutas |
| `Transit.Now` | 2 | Alfa_Rutas |
| `Transit` | 1 | Alfa_Rutas |
| `version` | 1 | Alfa_Rutas |

### Comodidades del motor

| Función | Usos | Módulos |
|---|---:|---|
| `QoL` | 5 | Alfa_Rutas |
| `QoL.Buttons` | 1 | Alfa_Rutas |
| `QoL.Flight` | 1 | Alfa_Rutas |
| `QoL.Riding` | 1 | Alfa_Rutas |
| `QoL.Spells` | 1 | Alfa_Rutas |
| `QoL.XP` | 1 | Alfa_Rutas |
| `QoL.mapa` | 1 | Alfa_Rutas |
| `QoL.x` | 1 | Alfa_Rutas |
| `QoL.y` | 1 | Alfa_Rutas |

### Equipo

| Función | Usos | Módulos |
|---|---:|---|
| `Gear.IsEnabled` | 4 | Alfa_Rutas |
| `Gear.QuestPick` | 4 | Alfa_Rutas |
| `Gear` | 3 | Alfa_Rutas |
| `Gear.GainText` | 2 | Alfa_Rutas |

### Mapas

| Función | Usos | Módulos |
|---|---:|---|
| `Maps.GetZoneLevels` | 2 | Alfa_Rutas |
| `Maps` | 1 | Alfa_Rutas |

### Interfaz del motor

| Función | Usos | Módulos |
|---|---:|---|
| `UI` | 1 | Alfa_Rutas |
| `UI.GearPick` | 1 | Alfa_Rutas |

## Con qué se cambia (1.4.8)

Lo que `tools/migrar.py` cambia solo (misma firma, mismas respuestas): `Compat.X` -> `N.Cliente.Y` (`motor/Alfa/Base/Cliente.lua`), la interfaz del motor -> el Kit y `N.Ventana`, y la capa (`motor/Alfa/Base/Capa.lua`). Lo que no está aquí todavía no tiene nombre de Alfa.

| Motor | Alfa |
|---|---|
| `Compat.GetLogQuests` | `N.Cliente.MisionesDelDiario` |
| `Compat.IsQuestReadyForTurnIn` | `N.Cliente.ListaParaEntregar` |
| `Compat.IsOnQuest` | `N.Cliente.EnMision` |
| `Compat.IsQuestCompleted` | `N.Cliente.MisionHecha` |
| `Compat.IsQuestFailed` | `N.Cliente.MisionFallida` |
| `Compat.IsQuestTrivial` | `N.Cliente.Trivial` |
| `Compat.GetQuestLevel` | `N.Cliente.NivelMision` |
| `Compat.GetQuestTitle` | `N.Cliente.TituloMision` |
| `Compat.GetQuestObjectives` | `N.Cliente.ObjetivosMision` |
| `Compat.ObjectiveLabel` | `N.Cliente.EtiquetaObjetivo` |
| `Compat.GetLogCap` | `N.Cliente.TopeDiario` |
| `Compat.RequestQuest` | `N.Cliente.PedirMision` |
| `Compat.GetPlayerInfo` | `N.Cliente.Jugador` |
| `Compat.GetPlayerFaction` | `N.Cliente.Faccion` |
| `Compat.GetSkillRank` | `N.Cliente.RangoOficio` |
| `Compat.GetSkillLineName` | `N.Cliente.NombreOficio` |
| `Compat.SKILL_LINES` | `N.Cliente.OFICIOS` |
| `Compat.IsSpellKnown` | `N.Cliente.ConoceHechizo` |
| `Compat.IsPlayerSpell` | `N.Cliente.HechizoDelJugador` |
| `Compat.GetFactionStanding` | `N.Cliente.Reputacion` |
| `Compat.GetBindLocation` | `N.Cliente.Hogar` |
| `Compat.GetMoney` | `N.Cliente.Dinero` |
| `Compat.InCombat` | `N.Cliente.EnCombate` |
| `Compat.MapToWorld` | `N.Cliente.MapaAMundo` |
| `Compat.WorldToMap` | `N.Cliente.MundoAMapa` |
| `Compat.GetPlayerWorldPosition` | `N.Cliente.PosicionJugador` |
| `Compat.GetPlayerMapPosition` | `N.Cliente.PosicionEnMapa` |
| `Compat.GetUnitMapPosition` | `N.Cliente.PosicionUnidad` |
| `Compat.GetUnitZone` | `N.Cliente.ZonaUnidad` |
| `Compat.GetContinentMap` | `N.Cliente.Continente` |
| `Compat.MapName` | `N.Cliente.NombreMapa` |
| `Compat.GetMapName` | `N.Cliente.NombreMapaJuego` |
| `Compat.GetAreaName` | `N.Cliente.NombreArea` |
| `Compat.GetPlayerFacing` | `N.Cliente.Orientacion` |
| `Compat.CanOpenWorldMap` | `N.Cliente.PuedeAbrirMapa` |
| `Compat.OpenWorldMap` | `N.Cliente.AbrirMapa` |
| `Compat.IsInInstance` | `N.Cliente.EnInstancia` |
| `Compat.GetInstanceMapID` | `N.Cliente.MapaInstancia` |
| `Compat.IsOnTaxi` | `N.Cliente.EnVuelo` |
| `Compat.RequestItem` | `N.Cliente.PedirObjeto` |
| `Compat.GetItemName` | `N.Cliente.NombreObjeto` |
| `Compat.GetItemQuality` | `N.Cliente.CalidadObjeto` |
| `Compat.GetItemCount` | `N.Cliente.CuantosObjetos` |
| `Compat.ItemLink` | `N.Cliente.EnlaceObjeto` |
| `Compat.ItemIcon` | `N.Cliente.IconoObjeto` |
| `Compat.ItemUsable` | `N.Cliente.ObjetoUsable` |
| `Compat.SpellIcon` | `N.Cliente.IconoHechizo` |
| `Compat.SpellLink` | `N.Cliente.EnlaceHechizo` |
| `Compat.GetSpellCooldown` | `N.Cliente.RecargaHechizo` |
| `Compat.RequestSpell` | `N.Cliente.PedirHechizo` |
| `Compat.UnitFullName` | `N.Cliente.NombreCompleto` |
| `Compat.GetNpcID` | `N.Cliente.IdPnj` |
| `Compat.SenderIsMe` | `N.Cliente.SoyYo` |
| `Compat.SenderIsUnit` | `N.Cliente.RemitenteEs` |
| `Compat.SenderName` | `N.Cliente.NombreRemitente` |
| `Compat.Now` | `N.Cliente.Ahora` |
| `Compat.IsSecret` | `N.Cliente.Secreto` |
| `Compat.Readable` | `N.Cliente.Legible` |
| `Compat.AddOnPresent` | `N.Cliente.HayAddon` |
| `Compat.IsShiftKeyDown` | `N.Cliente.Mayus` |
| `Compat.Supports` | `N.Cliente.Soporta` |
| `Theme.Color` | `K.Color` |
| `Theme.Hex` | `K.Hex` |
| `Theme.ClassColor` | `K.ColorClase` |
| `Theme.Accent` | `K.Acento` |
| `Theme.Legible` | `K.Legible` |
| `Theme.FontSpec` | `K.Letra` |
| `Theme.Font` | `K.Letra` |
| `Theme.SetFace` | `K.PonerCara` |
| `Theme.SetOutline` | `K.Contorno` |
| `Theme.Media` | `K.Medio` |
| `Theme.Pixel` | `K.Pixel` |
| `Theme.OnChanged` | `K.AlCambiarEstilo` |
| `Anim.To` | `K.Animar` |
| `Anim.Stop` | `K.TerminarAnimacion` |
| `Anim.IsRunning` | `K.Animando` |
| `Anim.FAST` | `K.RAPIDO` |
| `UI.ShowCopy` | `K.Copiar` |
| `UI.ShowOptions` | `N.Ventana.Abrir` |
| `UI.Options` | `N.Ventana` |
| `UI.Options.Select` | `N.Ventana.Seleccionar` |
| `UI.Options.Search` | `N.Ventana.Buscar` |
| `UI.Options.PagesOf` | `N.Ventana.PaginasDe` |
| `UI.Options.ControlDe` | `N.Ventana.ControlDe` |
| `UI.Options.RefreshNav` | `N.Ventana.Repintar` |
| `UI.Options.MenuAlfa` | `N.Ventana.MenuAlfa` |
| `UI.Options.MenuItems` | `N.Ventana.MenuItems` |
| `UI.Options.SectionOf` | `N.Ventana.SeccionDe` |
| `UI.Options.PageLabel` | `N.Ventana.EtiquetaDePagina` |
| `Nav.SetTarget` | `N.Viaje.Destino` |
| `Nav.GetTarget` | `N.Viaje.DestinoActual` |
| `Nav.IsOverride` | `N.Viaje.DestinoPropio` |
| `Nav.ReleaseTarget` | `N.Viaje.Soltar` |
| `Nav.ClearTarget` | `N.Viaje.Borrar` |
| `Nav.KeepTarget` | `N.Viaje.Retener` |
| `Nav.IsHeld` | `N.Viaje.Retenido` |
| `Nav.Hold` | `N.Viaje.Sostener` |
| `Nav.Unhold` | `N.Viaje.DejarDeSostener` |
| `Nav.MoveTarget` | `N.Viaje.Mover` |
| `Nav.GetTargetZoneName` | `N.Viaje.ZonaDestino` |
| `Nav.GetTargetWorld` | `N.Viaje.MundoDestino` |
| `Nav.TargetOffset` | `N.Viaje.Desfase` |
| `Nav.GetDistance` | `N.Viaje.DistanciaDestino` |
| `Nav.NextSpot` | `N.Viaje.OtroPunto` |
| `Nav.StartTrip` | `N.Viaje.Empezar` |
| `Nav.EndTrip` | `N.Viaje.Terminar` |
| `Nav.Trip` | `N.Viaje.ViajeActual` |
| `Nav.BackToGuide` | `N.Viaje.VolverALaGuia` |
| `Nav.GetRoute` | `N.Viaje.Tramos` |
| `Nav.EstimateTravel` | `N.Viaje.Estimar` |
| `Nav.GetTaxiNode` | `N.Viaje.Nodo` |
| `Nav.GetKnownTaxiNodes` | `N.Viaje.NodosConocidos` |
| `Nav.UnknownTaxiOn` | `N.Viaje.NodosPorAprender` |
| `Nav.BoundInn` | `N.Viaje.Posada` |
| `Nav.DEFAULT_RADIUS` | `N.Viaje.RADIO` |
| `FormatDistance` | `N.Viaje.Distancia` |
| `UIParent` | `N.Capa` |
| `ArrowHidden` | `N.FlechaOculta` |
| `ToggleHidden` | `N.AlternarOculto` |
| `GamepadUI` | `N.MandoActivo` |
| `DragLocked` | `N.ArrastreBloqueado` |
| `CloseOnEscape` | `N.CerrarConEsc` |
| `CreateFrameUnder` | `N.MarcoBajo` |

## `motor/`

Archivos de Alfa que viven dentro del motor (se cargan con su `.toc` y usan `ns`, su espacio).

| Archivo | Tipo | Usos de `ns.*` |
|---|---|---:|
| `motor/Alfa/Base/Ajustes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Base.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Capa.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Ciclo.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Cliente.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Comandos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Eventos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Ganchos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Mensajes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Paginas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Puente.lua` | nuevo de Alfa | 23 |
| `motor/Alfa/Base/Tiempos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Varios.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Core/Reemplazos.lua` | nuevo de Alfa | 8 |
| `motor/Alfa/Interfaz/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosGuia.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosVentanas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TitulosGuia.lua` | nuevo de Alfa | 1 |
| `motor/Alfa/Viaje/Aprende.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Comando.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Datos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Ruta.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Seguir.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Velocidad.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Viaje.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Maps/MinimapButton.lua` | reescribe uno de Polestar | 6 |
| `motor/Alfa/Nav/Alerts.lua` | reescribe uno de Polestar | 0 |
| `motor/Alfa/Nav/Arrow.lua` | reescribe uno de Polestar | 0 |
| `motor/Alfa/Quests/PartyChat.lua` | reescribe uno de Polestar | 0 |
| `motor/Alfa/Rares/Toast.lua` | reescribe uno de Polestar | 5 |
| `motor/Alfa/Theme/Theme.lua` | reescribe uno de Polestar | 6 |
| `motor/Alfa/Theme/Widgets.lua` | reescribe uno de Polestar | 284 |
| `motor/Alfa/UI/Dungeons.lua` | reescribe uno de Polestar | 2 |
| `motor/Alfa/UI/GameMenu.lua` | reescribe uno de Polestar | 0 |
| `motor/Alfa/UI/GuideFrame.lua` | reescribe uno de Polestar | 765 |
| `motor/Alfa/UI/Lookup.lua` | reescribe uno de Polestar | 11 |
| `motor/Alfa/UI/Options.lua` | reescribe uno de Polestar | 8 |
| `motor/Alfa/UI/Picker.lua` | reescribe uno de Polestar | 406 |
| `motor/Alfa/UI/StepList.lua` | reescribe uno de Polestar | 79 |
| `motor/Alfa/UI/Welcome.lua` | reescribe uno de Polestar | 0 |
| `motor/Alfa/UI/WhatsNew.lua` | reescribe uno de Polestar | 0 |

Lo que más usan de `ns`:

| Función | Usos |
|---|---:|
| `ns.Theme.Media` | 88 |
| `ns.Widgets.Color` | 78 |
| `ns.Theme.Color` | 45 |
| `ns.Theme.Metric` | 33 |
| `ns.Theme.Wash` | 32 |
| `ns.Theme.Accent` | 32 |
| `ns.Theme.CUT` | 30 |
| `ns.Widgets.Text` | 30 |
| `ns.T` | 27 |
| `ns.Guides` | 26 |
| `ns.Anim.To` | 24 |
| `ns.Guides.Get` | 24 |
| `ns.Widgets.SetButtonText` | 24 |
| `ns.Theme.SkinKey` | 21 |
| `ns.Widgets.Tooltip` | 20 |
| `ns.Widgets.Painter` | 20 |
| `ns.Theme.Skin` | 19 |
| `ns.Widgets.HideTooltip` | 17 |
| `ns.UI.ShowPicker` | 16 |
| `ns.Guides.List` | 16 |
| `ns.Theme.Kit` | 15 |
| `ns.Theme.CutShape` | 15 |
| `ns.Engine` | 15 |
| `ns.Theme.Hex` | 15 |
| `ns.Widgets.ShowMenu` | 15 |
| `ns.Widgets.Tex` | 13 |
| `ns.Nav` | 12 |
| `ns.Widgets.Hover` | 12 |
| `ns.QoL` | 11 |
| `ns.Compat` | 11 |
| `ns.Anim.FAST` | 11 |
| `ns.Theme.VerbIcon` | 11 |
| `ns.Widgets.ScrollTo` | 11 |
| `ns.Widgets.Divider` | 11 |
| `ns.UI.StepList` | 10 |
| `ns.UI.Packs` | 10 |
| `ns.UI` | 9 |
| `ns.Theme.OnChanged` | 9 |
| `ns.Widgets.IconButton` | 9 |
| `ns.UI.LevelRange` | 9 |

## Parches (`tools/parches.py`)

Cada parche cambia un texto de un archivo de Polestar al construir (`tools/build.py`).

| Parte | Parches |
|---|---:|
| `Alfa/Core` | 77 |
| `Alfa/UI` | 40 |
| `Alfa/Nav` | 19 |
| `Alfa/QoL` | 15 |
| `Alfa/Gear` | 10 |
| `Alfa/Maps` | 9 |
| `Alfa/Quests` | 9 |
| `Alfa/Lookup` | 7 |
| `Alfa/Rares` | 2 |
| `Alfa/Alts` | 2 |
| `Alfa/Theme` | 1 |
| `Alfa_Nav` | 1 |
| `Alfa` | 1 |
| `Alfa/Talents` | 1 |
| `Alfa_esMX` | 1 |
| `Alfa_esES` | 1 |

| Archivo | Parches |
|---|---:|
| `Alfa/Core/Engine.lua` | 39 |
| `Alfa/Core/Init.lua` | 12 |
| `Alfa/Core/Guides.lua` | 9 |
| `Alfa/Quests/Party.lua` | 9 |
| `Alfa/Gear/Pawn.lua` | 7 |
| `Alfa/Nav/Travel.lua` | 7 |
| `Alfa/Lookup/Codex.lua` | 6 |
| `Alfa/Nav/Nav.lua` | 6 |
| `Alfa/UI/Thanks.lua` | 6 |
| `Alfa/QoL/Buttons.lua` | 5 |
| `Alfa/UI/Options.lua` | 5 |
| `Alfa/Nav/Journey.lua` | 4 |
| `Alfa/UI/ClassToast.lua` | 4 |
| `Alfa/UI/GuideEnd.lua` | 4 |
| `Alfa/UI/RouteChoice.lua` | 4 |
| `Alfa/Core/Automation.lua` | 3 |
| `Alfa/Core/Data.lua` | 3 |
| `Alfa/Gear/Options.lua` | 3 |
| `Alfa/Maps/Maps.lua` | 3 |
| `Alfa/Maps/TravelPins.lua` | 3 |
| `Alfa/QoL/Options.lua` | 3 |
| `Alfa/UI/GearScales.lua` | 3 |
| `Alfa/UI/WhileHere.lua` | 3 |
| `Alfa/Core/Levels.lua` | 2 |
| `Alfa/Core/Names.lua` | 2 |
| `Alfa/Core/Update.lua` | 2 |
| `Alfa/Nav/Transit.lua` | 2 |
| `Alfa/QoL/ClassQuests.lua` | 2 |
| `Alfa/QoL/Restock.lua` | 2 |
| `Alfa/UI/ClassCard.lua` | 2 |
| `Alfa/UI/Launcher.lua` | 2 |
| `Alfa/UI/LevelTip.lua` | 2 |
| `Alfa/UI/UpdateCard.lua` | 2 |
| `Alfa/Alfa.toc` | 1 |
| `Alfa/Alts/Snapshot.lua` | 1 |
| `Alfa/Alts/View.lua` | 1 |
| `Alfa/Core/Closes.lua` | 1 |
| `Alfa/Core/Compat.lua` | 1 |
| `Alfa/Core/Core.xml` | 1 |
| `Alfa/Core/GuideTexts.lua` | 1 |
| `Alfa/Core/Unlocks.lua` | 1 |
| `Alfa/Lookup/Guide.lua` | 1 |
| `Alfa/Maps/FlightTimer.lua` | 1 |
| `Alfa/Maps/MinimapButton.lua` | 1 |
| `Alfa/Maps/RouteLines.lua` | 1 |
| `Alfa/QoL/Death.lua` | 1 |
| `Alfa/QoL/Rest.lua` | 1 |
| `Alfa/QoL/Social.lua` | 1 |
| `Alfa/Rares/Rares.lua` | 1 |
| `Alfa/Rares/View.lua` | 1 |
| `Alfa/Talents/View.lua` | 1 |
| `Alfa/Theme/GameSkins.lua` | 1 |
| `Alfa/UI/Import.lua` | 1 |
| `Alfa/UI/QuestieTurnIns.lua` | 1 |
| `Alfa/UI/UI.lua` | 1 |
| `Alfa_Nav/Alfa_Nav.toc` | 1 |
| `Alfa_esES/Interface.lua` | 1 |
| `Alfa_esMX/Interface.lua` | 1 |

## Datos (para la fase 2)

Qué piden los módulos a las bases del motor y qué campos leen de lo que devuelven.
Los campos son aproximados: las variables asignadas con esa llamada y sus `.campo` en las 80 líneas siguientes.

### Codex

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Codex.Quest` | 32 | `level`, `end`, `objectives`, `start`, `id`, `choices`, `minLevel`, `rewards`, `xp`, `pre`, `preAny`, `title`, `zone` |
| `Codex.IsLoaded` | 30 |  |
| `Codex` | 18 |  |
| `Codex.Npc` | 8 | `spawns`, `instance`, `name`, `level`, `boss`, `elite`, `rare` |
| `Codex.Item` | 4 | `kind`, `sources` |
| `Codex.Object` | 4 | `spawns`, `name` |
| `Codex.Name` | 3 |  |
| `Codex.Load` | 2 |  |
| `Codex.NeedGroup` | 2 |  |
| `Codex.Each` | 1 |  |
| `Codex.WithRole` | 1 |  |

### QuestDB

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `QuestDB.IsLoaded` | 10 |  |
| `QuestDB` | 6 |  |
| `QuestDB.GetQuest` | 4 |  |
| `QuestDB.QuestRecord` | 4 |  |
| `QuestDB.EachSpawn` | 2 |  |
| `QuestDB.F` | 2 |  |
| `QuestDB.TimeLimit` | 2 |  |
| `QuestDB.Each` | 1 |  |

### ItemDB

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `ItemDB` | 3 |  |
| `ItemDB.Get` | 2 |  |
| `ItemDB.ItemName` | 2 |  |
| `ItemDB.Quest` | 2 |  |

### Lookup

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Lookup.Nearest` | 7 |  |
| `Lookup.BestSource` | 4 | `detail`, `label`, `whyText`, `available`, `why` |
| `Lookup.Sources` | 4 |  |
| `Lookup` | 2 |  |
| `Lookup.ProfessionName` | 2 |  |
| `Lookup.QuestEnd` | 2 | `npc`, `spawn`, `hostile`, `id`, `name`, `object` |
| `Lookup.QuestFor` | 2 | `classes` |
| `Lookup.SpawnZ` | 2 |  |

### Nav

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Nav` | 8 |  |
| `Nav.GetTravelData` | 4 |  |
| `Nav.travel` | 4 |  |
| `Nav.Fits` | 2 |  |
| `Nav.GetMode` | 2 |  |
| `Nav.ResetArrowPosition` | 2 |  |
| `Nav.Find` | 1 |  |
| `Nav.Go` | 1 |  |
| `Nav.KINDS` | 1 |  |
| `Nav.arrow` | 1 |  |
| `Nav.nearby` | 1 |  |

### Dungeons

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Dungeons` | 6 |  |
| `Dungeons.Get` | 3 |  |
| `Dungeons.List` | 3 |  |
| `Dungeons.Entrance` | 2 |  |
| `Dungeons.Load` | 2 |  |
| `Dungeons.PlanStops` | 2 |  |
| `Dungeons.Quests` | 2 |  |
| `Dungeons.f` | 1 |  |
| `Dungeons.map` | 1 |  |
| `Dungeons.x` | 1 |  |
| `Dungeons.y` | 1 |  |

### Guides

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Guides.Get` | 4 | `steps` |
| `Guides` | 3 |  |
| `Guides.CandidateMatches` | 2 |  |
| `Guides.Matches` | 1 |  |

### Levels

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Levels` | 6 |  |
| `Levels.MobXP` | 4 |  |
| `Levels.Share` | 4 |  |
| `Levels.LEVEL_XP` | 3 |  |
| `Levels.MAX_LEVEL` | 1 |  |

### Search

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Search.Query` | 4 |  |
| `Search` | 3 |  |
| `Search.Fold` | 2 |  |
| `Search.place` | 2 |  |
| `Search.seg` | 2 |  |
| `Search.find` | 1 |  |
| `Search.por` | 1 |  |

### Lo que arma el Codex del motor en cada registro

Los campos de cada `decode*` de `Lookup/Codex.lua`, con los de sus partes (fuentes, metas, jefes, entrada): la forma que tendría que dar una base propia.

| Registro | Campos |
|---|---|
| Faction | `id`, `name`, `side` |
| Instance | `approx`, `areaId`, `bosses`, `entrance`, `f`, `forever`, `key`, `kind`, `levels`, `name`, `npc`, `object`, `x`, `y` |
| Item | `id`, `kind`, `name`, `quality`, `repFaction`, `repStanding`, `reqLevel`, `reqSkill`, `reqSkillRank`, `sources`, `spell`, `status` |
| Npc | `boss`, `elite`, `faction`, `id`, `instance`, `level`, `levelMax`, `loot`, `name`, `rare`, `spawns`, `subName` |
| Object | `faction`, `id`, `loot`, `mailbox`, `name`, `spawns`, `treasure` |
| Quest | `choices`, `classes`, `end`, `faction`, `id`, `item`, `level`, `minLevel`, `npc`, `object`, `objectives`, `pre`, `preAny`, `races`, `repFaction`, `repStanding`, `rewards`, `start`, `tame`, `title`, `type`, `xp`, `zone` |
| Spell | `class`, `id`, `item`, `kind`, `name` |

