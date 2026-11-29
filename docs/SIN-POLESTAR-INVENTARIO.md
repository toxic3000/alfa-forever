# Alfa sin Polestar: inventario (fase 1)

Lo arma `python -I tools/sin_polestar.py` (no se edita a mano). Plan: `docs/PLAN-SIN-POLESTAR.md`.
Es un conteo por texto: sirve para ver cuánto falta de una versión a otra, no como lista exacta.

## Resumen

| Qué | Cuántos |
|---|---:|
| Usos del motor desde `src/` (`A.*`, `Alfa.*` y sus alias) | 2266 |
| Usos del motor (`ns.*`) desde los archivos propios de `motor/` | 2808 |
| Parches a archivos de Polestar (`tools/parches.py`: PARCHES + AGREGADOS) | 193 + 3 |
| Archivos de `motor/` que reescriben uno de Polestar | 16 |
| Archivos de `motor/` nuevos de Alfa (pero cargados dentro del motor) | 18 |
| **Total (lo que `prueba.py` dice como «POLESTAR: N usos»)** | **5286** |

## Desde `src/`, por parte del motor

| Parte | Usos |
|---|---:|
| Navegación | 675 |
| Datos | 657 |
| Motor de guías | 424 |
| Interfaz del motor | 201 |
| Núcleo del motor (eventos, ajustes, tiempos, comandos) | 102 |
| Comodidades del motor | 89 |
| Mapas | 68 |
| Equipo | 37 |
| Raros | 13 |

## Desde `src/`, por módulo

| Módulo | Usos | Lo que más usa |
|---|---:|---|
| Alfa_Rutas | 1094 | Engine 234, Nav 205, Codex 127, PlayerPoint 82, UI 75 |
| Alfa_Mundo | 239 | Pins 66, Nav 50, Maps 39, Codex 22, RouteStrokes 16 |
| Alfa_Enciclopedia | 179 | Codex 57, Lookup 48, Engine 9, Pins 9, ItemDB 8 |
| Alfa_Inicio | 108 | Engine 31, Dungeons 14, Gear 13, QoL 13, Nav 9 |
| Alfa_Mazmorras | 105 | Dungeons 84, Codex 9, Pins 6, UI 3, L 1 |
| Alfa_Nucleo | 105 | Theme 47, Gamepad 19, Engine 10, Widgets 9, Maps 6 |
| Alfa_Manada | 83 | Nav 42, Pins 20, Rares 8, Engine 6, Dungeons 6 |
| Alfa_Recoleccion | 54 | Nav 30, FormatDistance 8, Engine 5, Pins 5, Maps 3 |
| Alfa_Comodidades | 53 | Widgets 14, Nav 9, Theme 8, Maps 8, Engine 3 |
| Alfa_Bolsas | 52 | QoL 29, QuestDB 11, Codex 7, Theme 3, Nav 2 |
| Alfa_Builds | 46 | ItemDB 9, Codex 9, Lookup 8, Widgets 6, Nav 5 |
| Alfa_Bienvenida | 44 | Nav 11, UI 7, Widgets 6, Engine 4, Gear 3 |
| Alfa_Lya | 41 | Nav 14, QoL 13, Engine 6, Lookup 3, La 2 |
| Alfa_Comercio | 31 | Codex 11, QoL 8, Nav 7, Lookup 3, Gear 2 |
| Alfa_Pesca | 18 | Codex 10, Pins 5, Lookup 3 |
| Alfa_Combate | 11 | QuestDB 8, Gear 3 |
| Alfa_Curacion | 3 | Gear 3 |

## Desde `src/`, por función usada

Agrupado por parte; `Parte` sola = la tabla o el espacio entero (sin función).

### Navegación

| Función | Usos | Módulos |
|---|---:|---|
| `Nav` | 100 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Comercio, Alfa_Comodidades, Alfa_Enciclopedia y 7 más |
| `Nav.SetTarget` | 54 | Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Lya, Alfa_Manada, Alfa_Mundo y 2 más |
| `Nav.GetTarget` | 53 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Lya, Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion y 1 más |
| `Nav.StartTrip` | 28 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Lya, Alfa_Manada, Alfa_Mundo, Alfa_Rutas |
| `Nav.GetTravelData` | 14 | Alfa_Comodidades, Alfa_Mundo, Alfa_Rutas |
| `Nav.nearby` | 13 | Alfa_Bolsas, Alfa_Comercio, Alfa_Inicio, Alfa_Lya, Alfa_Mundo, Alfa_Nucleo y 2 más |
| `Nav.travel` | 13 | Alfa_Mundo, Alfa_Rutas |
| `Nav.ReleaseTarget` | 12 | Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Nav.Trip` | 8 | Alfa_Manada, Alfa_Rutas |
| `Nav.EndTrip` | 7 | Alfa_Manada, Alfa_Rutas |
| `Nav.GetRoute` | 7 | Alfa_Rutas |
| `Nav.GetTaxiNode` | 6 | Alfa_Comodidades, Alfa_Mundo, Alfa_Rutas |
| `Nav.TargetOffset` | 6 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Rutas |
| `Nav.clave` | 6 | Alfa_Rutas |
| `Nav.OtroLugar` | 5 | Alfa_Recoleccion |
| `Nav.BackToGuide` | 4 | Alfa_Mundo, Alfa_Rutas |
| `Nav.GetTargetZoneName` | 4 | Alfa_Inicio, Alfa_Rutas |
| `Nav.ResetArrowPosition` | 4 | Alfa_Bienvenida, Alfa_Rutas |
| `Nav.Ir` | 3 | Alfa_Rutas |
| `Nav.IsOverride` | 3 | Alfa_Rutas |
| `Nav.MoveTarget` | 3 | Alfa_Manada, Alfa_Rutas |
| `Nav.label` | 3 | Alfa_Bienvenida, Alfa_Rutas |
| `Nav.BoundInn` | 2 | Alfa_Rutas |
| `Nav.ClearTarget` | 2 | Alfa_Lya |
| `Nav.Fits` | 2 | Alfa_Rutas |
| `Nav.GetKnownTaxiNodes` | 2 | Alfa_Rutas |
| `Nav.GetTargetWorld` | 2 | Alfa_Mundo |
| `Nav.IsHeld` | 2 | Alfa_Manada |
| `Nav.KeepTarget` | 2 | Alfa_Manada |
| `Nav.SayGuideHidden` | 2 | Alfa_Manada |
| `Nav.SayHandedOff` | 2 | Alfa_Manada |
| `Nav.UnknownTaxiOn` | 2 | Alfa_Mundo |
| `Nav.name` | 2 | Alfa_Rutas |
| `Nav.EstimateTravel` | 1 | Alfa_Rutas |
| `Nav.Find` | 1 | Alfa_Rutas |
| `Nav.Go` | 1 | Alfa_Rutas |
| `Nav.HorarioDeLaManada` | 1 | Alfa_Mundo |
| `Nav.KINDS` | 1 | Alfa_Rutas |
| `Nav.MEDIA` | 1 | Alfa_Recoleccion |
| `Nav.ProfessionName` | 1 | Alfa_Rutas |
| `Nav.alerts` | 1 | Alfa_Nucleo |
| `Nav.area` | 1 | Alfa_Bienvenida |
| `Nav.arrow` | 1 | Alfa_Rutas |
| `Nav.danger` | 1 | Alfa_Rutas |
| `Nav.f` | 1 | Alfa_Rutas |
| `Nav.map` | 1 | Alfa_Rutas |
| `Nav.x` | 1 | Alfa_Rutas |
| `Nav.y` | 1 | Alfa_Rutas |
| `Pins.SetLayer` | 41 | Alfa_Enciclopedia, Alfa_Manada, Alfa_Mazmorras, Alfa_Mundo, Alfa_Pesca, Alfa_Recoleccion y 1 más |
| `Pins` | 32 | Alfa_Enciclopedia, Alfa_Manada, Alfa_Mazmorras, Alfa_Mundo, Alfa_Pesca, Alfa_Recoleccion y 1 más |
| `Pins.ClearLayer` | 30 | Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Mundo, Alfa_Pesca, Alfa_Rutas |
| `Pins.SetLayerVisible` | 15 | Alfa_Enciclopedia, Alfa_Manada, Alfa_Mundo |
| `Pins.GetLayer` | 6 | Alfa_Mundo |
| `Pins.IsLayerVisible` | 4 | Alfa_Mundo |
| `Pins.IconPack` | 2 | Alfa_Mundo |
| `Pins.alfaDistancia` | 2 | Alfa_Mundo |
| `Pins.pines` | 2 | Alfa_Mundo |
| `Pins.MinimapView` | 1 | Alfa_Recoleccion |
| `Pins.Project` | 1 | Alfa_Recoleccion |
| `Pins.u` | 1 | Alfa_Mundo |
| `Pins.v` | 1 | Alfa_Mundo |
| `PlayerPoint` | 57 | Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Rutas |
| `PlayerPoint.nivel` | 7 | Alfa_Rutas |
| `PlayerPoint.oro` | 5 | Alfa_Rutas |
| `PlayerPoint.pos` | 3 | Alfa_Rutas |
| `PlayerPoint.slot` | 3 | Alfa_Rutas |
| `PlayerPoint.usadas` | 3 | Alfa_Rutas |
| `PlayerPoint.xp` | 3 | Alfa_Rutas |
| `PlayerPoint.real` | 2 | Alfa_Rutas |
| `PlayerPoint.ClearAllPoints` | 1 | Alfa_Rutas |
| `PlayerPoint.Halo` | 1 | Alfa_Rutas |
| `PlayerPoint.Late` | 1 | Alfa_Rutas |
| `PlayerPoint.SetFrameLevel` | 1 | Alfa_Rutas |
| `PlayerPoint.SetParent` | 1 | Alfa_Rutas |
| `PlayerPoint.SetPoint` | 1 | Alfa_Rutas |
| `PlayerPoint.Show` | 1 | Alfa_Rutas |
| `PlayerPoint.Texto` | 1 | Alfa_Rutas |
| `FormatDistance` | 21 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Lya, Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion y 1 más |
| `FormatDistance.lejos` | 1 | Alfa_Recoleccion |
| `FormatDistance.texto` | 1 | Alfa_Recoleccion |
| `RouteStrokes` | 5 | Alfa_Mundo |
| `RouteStrokes.trazos` | 2 | Alfa_Mundo |
| `RouteStrokes.IsShown` | 1 | Alfa_Mundo |
| `RouteStrokes.LINE_WIDTH` | 1 | Alfa_Mundo |
| `RouteStrokes.LINE_WIDTHS` | 1 | Alfa_Mundo |
| `RouteStrokes.Live` | 1 | Alfa_Mundo |
| `RouteStrokes.Map` | 1 | Alfa_Mundo |
| `RouteStrokes.New` | 1 | Alfa_Mundo |
| `RouteStrokes.Path` | 1 | Alfa_Mundo |
| `RouteStrokes.Show` | 1 | Alfa_Mundo |
| `RouteStrokes.usados` | 1 | Alfa_Mundo |
| `RouteLines` | 3 | Alfa_Mundo |
| `RouteLines.DOT_COLORS` | 2 | Alfa_Mundo |
| `RouteLines.GetPaths` | 2 | Alfa_Mundo |
| `RouteLines.Style` | 2 | Alfa_Mundo |
| `DirectTravelCost` | 5 | Alfa_Mazmorras, Alfa_Rutas |

### Datos

| Función | Usos | Módulos |
|---|---:|---|
| `Codex.IsLoaded` | 58 | Alfa_Bolsas, Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Mundo y 3 más |
| `Codex.Quest` | 50 | Alfa_Bolsas, Alfa_Enciclopedia, Alfa_Pesca, Alfa_Rutas |
| `Codex` | 37 | Alfa_Bolsas, Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Mundo y 3 más |
| `Codex.Npc` | 24 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Rutas |
| `Codex.Item` | 17 | Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Rutas |
| `Codex.Load` | 13 | Alfa_Bolsas, Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mundo, Alfa_Pesca y 1 más |
| `Codex.Each` | 10 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Mundo, Alfa_Rutas |
| `Codex.Name` | 9 | Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Pesca, Alfa_Rutas |
| `Codex.Object` | 7 | Alfa_Enciclopedia, Alfa_Pesca, Alfa_Rutas |
| `Codex.Spell` | 5 | Alfa_Enciclopedia |
| `Codex.WithRole` | 5 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Rutas |
| `Codex.Faction` | 4 | Alfa_Enciclopedia, Alfa_Rutas |
| `Codex.Instance` | 4 | Alfa_Enciclopedia, Alfa_Mazmorras |
| `Codex.Preload` | 4 | Alfa_Enciclopedia |
| `Codex.FollowUps` | 2 | Alfa_Rutas |
| `Codex.Index` | 2 | Alfa_Enciclopedia |
| `Codex.Meta` | 2 | Alfa_Enciclopedia |
| `Codex.NeedGroup` | 2 | Alfa_Rutas |
| `Dungeons` | 17 | Alfa_Inicio, Alfa_Manada, Alfa_Mazmorras, Alfa_Rutas |
| `Dungeons.List` | 10 | Alfa_Inicio, Alfa_Manada, Alfa_Mazmorras, Alfa_Rutas |
| `Dungeons.Get` | 5 | Alfa_Mazmorras, Alfa_Rutas |
| `Dungeons.BestAt` | 4 | Alfa_Inicio, Alfa_Mazmorras |
| `Dungeons.EnemyCapital` | 4 | Alfa_Inicio, Alfa_Mazmorras |
| `Dungeons.HandinPlan` | 4 | Alfa_Mazmorras |
| `Dungeons.Load` | 4 | Alfa_Mazmorras, Alfa_Rutas |
| `Dungeons.ObjectiveText` | 4 | Alfa_Mazmorras |
| `Dungeons.Quests` | 4 | Alfa_Mazmorras, Alfa_Rutas |
| `Dungeons.b` | 4 | Alfa_Mazmorras |
| `Dungeons.file` | 4 | Alfa_Mazmorras |
| `Dungeons.l` | 4 | Alfa_Mazmorras |
| `Dungeons.lift` | 4 | Alfa_Mazmorras |
| `Dungeons.r` | 4 | Alfa_Mazmorras |
| `Dungeons.t` | 4 | Alfa_Mazmorras |
| `Dungeons.Meta` | 3 | Alfa_Manada |
| `Dungeons.Art` | 2 | Alfa_Mazmorras |
| `Dungeons.Attune` | 2 | Alfa_Mazmorras |
| `Dungeons.AttunementState` | 2 | Alfa_Mazmorras |
| `Dungeons.Attunements` | 2 | Alfa_Mazmorras |
| `Dungeons.EnemyEntrance` | 2 | Alfa_Mazmorras |
| `Dungeons.Entrance` | 2 | Alfa_Rutas |
| `Dungeons.Find` | 2 | Alfa_Mazmorras |
| `Dungeons.GuideTo` | 2 | Alfa_Mazmorras |
| `Dungeons.GuideToPoint` | 2 | Alfa_Mazmorras |
| `Dungeons.HandIn` | 2 | Alfa_Mazmorras |
| `Dungeons.HandinText` | 2 | Alfa_Mazmorras |
| `Dungeons.PickUp` | 2 | Alfa_Mazmorras |
| `Dungeons.PickupPlan` | 2 | Alfa_Mazmorras |
| `Dungeons.PlanStops` | 2 | Alfa_Rutas |
| `Dungeons.Quest` | 2 | Alfa_Mazmorras |
| `Dungeons.QuestFor` | 2 | Alfa_Mazmorras |
| `Dungeons.QuestXP` | 2 | Alfa_Mazmorras |
| `Dungeons.key` | 2 | Alfa_Inicio, Alfa_Mazmorras |
| `Dungeons.min` | 2 | Alfa_Inicio |
| `Dungeons.Bosses` | 1 | Alfa_Mazmorras |
| `Dungeons.ForMap` | 1 | Alfa_Mazmorras |
| `Dungeons.f` | 1 | Alfa_Rutas |
| `Dungeons.map` | 1 | Alfa_Rutas |
| `Dungeons.nombre` | 1 | Alfa_Inicio |
| `Dungeons.x` | 1 | Alfa_Rutas |
| `Dungeons.y` | 1 | Alfa_Rutas |
| `Lookup` | 17 | Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Lya, Alfa_Pesca, Alfa_Rutas |
| `Lookup.Guide` | 15 | Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Lya, Alfa_Pesca, Alfa_Rutas |
| `Lookup.Nearest` | 13 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.QuestBlock` | 13 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.PlayerInfo` | 12 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.Sources` | 11 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.BestSource` | 7 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.ProfessionName` | 6 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.QuestSide` | 4 | Alfa_Enciclopedia |
| `Lookup.QuestFor` | 3 | Alfa_Enciclopedia, Alfa_Rutas |
| `Lookup.AcceptPre` | 2 | Alfa_Rutas |
| `Lookup.BuildGuide` | 2 | Alfa_Rutas |
| `Lookup.CuratedGuide` | 2 | Alfa_Enciclopedia |
| `Lookup.QuestEnd` | 2 | Alfa_Rutas |
| `Lookup.Show` | 2 | Alfa_Builds |
| `Lookup.SideOK` | 2 | Alfa_Enciclopedia |
| `Lookup.SpawnZ` | 2 | Alfa_Rutas |
| `Lookup.Subtitle` | 2 | Alfa_Builds |
| `Lookup.lado` | 1 | Alfa_Enciclopedia |
| `Lookup.serie` | 1 | Alfa_Enciclopedia |
| `QuestDB.IsLoaded` | 20 | Alfa_Inicio, Alfa_Rutas |
| `QuestDB` | 15 | Alfa_Bolsas, Alfa_Combate, Alfa_Inicio, Alfa_Mundo, Alfa_Rutas |
| `QuestDB.QuestRecord` | 9 | Alfa_Rutas |
| `QuestDB.F` | 8 | Alfa_Rutas |
| `QuestDB.IsRunning` | 6 | Alfa_Bolsas, Alfa_Combate |
| `QuestDB.PlayerContext` | 6 | Alfa_Rutas |
| `QuestDB.GetQuestTitle` | 5 | Alfa_Bolsas, Alfa_Mundo, Alfa_Rutas |
| `QuestDB.GetQuest` | 4 | Alfa_Rutas |
| `QuestDB.IsEligible` | 4 | Alfa_Rutas |
| `QuestDB.Load` | 4 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.ObjectivesForItem` | 4 | Alfa_Bolsas |
| `QuestDB.CheckAvailable` | 2 | Alfa_Rutas |
| `QuestDB.EachSpawn` | 2 | Alfa_Rutas |
| `QuestDB.EntityName` | 2 | Alfa_Rutas |
| `QuestDB.FollowUps` | 2 | Alfa_Rutas |
| `QuestDB.GreyLevel` | 2 | Alfa_Rutas |
| `QuestDB.NameplateIcon` | 2 | Alfa_Combate |
| `QuestDB.ObjectivesForNpc` | 2 | Alfa_Combate |
| `QuestDB.TimeLimit` | 2 | Alfa_Rutas |
| `QuestDB.Each` | 1 | Alfa_Rutas |
| `ItemDB` | 7 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Rutas |
| `ItemDB.Get` | 6 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Rutas |
| `ItemDB.ItemName` | 4 | Alfa_Builds, Alfa_Rutas |
| `ItemDB.Load` | 4 | Alfa_Builds, Alfa_Enciclopedia |
| `ItemDB.IsLoaded` | 3 | Alfa_Enciclopedia |
| `ItemDB.Quest` | 2 | Alfa_Rutas |
| `Search` | 6 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Rutas |
| `Search.Query` | 6 | Alfa_Mundo, Alfa_Rutas |
| `Search.Fold` | 4 | Alfa_Enciclopedia, Alfa_Rutas |
| `Search.LocalName` | 2 | Alfa_Enciclopedia |
| `Search.place` | 2 | Alfa_Rutas |
| `Search.seg` | 2 | Alfa_Rutas |
| `Search.find` | 1 | Alfa_Rutas |
| `Search.por` | 1 | Alfa_Rutas |
| `Names.Npc` | 2 | Alfa_Builds |
| `Names` | 1 | Alfa_Builds |

### Motor de guías

| Función | Usos | Módulos |
|---|---:|---|
| `Engine.GetGuide` | 76 | Alfa_Inicio, Alfa_Lya, Alfa_Nucleo, Alfa_Recoleccion, Alfa_Rutas |
| `Engine` | 55 | Alfa_Bienvenida, Alfa_Builds, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya y 4 más |
| `Engine.GetLiveStep` | 32 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Nucleo, Alfa_Rutas |
| `Engine.GetStepView` | 16 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Nucleo, Alfa_Rutas |
| `Engine.GetProgress` | 11 | Alfa_Inicio, Alfa_Nucleo, Alfa_Rutas |
| `Engine.GetTabs` | 11 | Alfa_Enciclopedia, Alfa_Rutas |
| `Engine.SelectTab` | 11 | Alfa_Enciclopedia, Alfa_Rutas |
| `Engine.GetStepIndex` | 10 | Alfa_Inicio, Alfa_Manada, Alfa_Rutas |
| `Engine.Goto` | 10 | Alfa_Rutas |
| `Engine.GetWaypoint` | 8 | Alfa_Recoleccion, Alfa_Rutas |
| `Engine.OpenTab` | 8 | Alfa_Enciclopedia, Alfa_Rutas |
| `Engine.SetGuide` | 6 | Alfa_Enciclopedia, Alfa_Rutas |
| `Engine.WantsQuest` | 6 | Alfa_Comodidades, Alfa_Lya, Alfa_Rutas |
| `Engine.GetGuideState` | 4 | Alfa_Rutas |
| `Engine.IsQuestSkipped` | 4 | Alfa_Rutas |
| `Engine.ReopenClosedTab` | 4 | Alfa_Rutas |
| `Engine.SkipQuest` | 4 | Alfa_Rutas |
| `Engine.SkipUpTo` | 4 | Alfa_Rutas |
| `Engine.TrainingAdvice` | 4 | Alfa_Builds, Alfa_Inicio |
| `Engine.CloseTab` | 3 | Alfa_Rutas |
| `Engine.GetStepCount` | 3 | Alfa_Rutas |
| `Engine.Applies` | 2 | Alfa_Rutas |
| `Engine.GetCurrentStep` | 2 | Alfa_Inicio |
| `Engine.GoalDone` | 2 | Alfa_Rutas |
| `Engine.ResetProgress` | 2 | Alfa_Rutas |
| `Engine.StepNumber` | 2 | Alfa_Inicio |
| `Engine.StepTotal` | 2 | Alfa_Inicio |
| `Engine.Unskip` | 2 | Alfa_Rutas |
| `Engine.npc` | 2 | Alfa_Rutas |
| `Engine.spawns` | 2 | Alfa_Rutas |
| `Engine.HacerLugar` | 1 | Alfa_Rutas |
| `Engine.MAX_TABS` | 1 | Alfa_Rutas |
| `Engine.nombre` | 1 | Alfa_Rutas |
| `Guides.Get` | 24 | Alfa_Enciclopedia, Alfa_Rutas |
| `Guides` | 16 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Guides.GuideMatches` | 8 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Guides.List` | 8 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Guides.Suggestions` | 4 | Alfa_Rutas |
| `Guides.CandidateMatches` | 2 | Alfa_Rutas |
| `Guides.QuestGuides` | 2 | Alfa_Rutas |
| `Guides.Suggest` | 2 | Alfa_Rutas |
| `Guides.SuggestSource` | 2 | Alfa_Inicio |
| `Guides.id` | 2 | Alfa_Rutas |
| `Guides.title` | 2 | Alfa_Rutas |
| `Guides.Matches` | 1 | Alfa_Rutas |
| `Guides.activa` | 1 | Alfa_Rutas |
| `Guides.category` | 1 | Alfa_Rutas |
| `Guides.indice` | 1 | Alfa_Rutas |
| `Levels` | 9 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Levels.Share` | 6 | Alfa_Enciclopedia, Alfa_Rutas |
| `Levels.MAX_LEVEL` | 4 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Levels.MobXP` | 4 | Alfa_Rutas |
| `Levels.LEVEL_XP` | 3 | Alfa_Rutas |
| `CharState` | 4 | Alfa_Rutas |
| `RegisterPack` | 4 | Alfa_Rutas |
| `RegisterGuide` | 3 | Alfa_Rutas |

### Interfaz del motor

| Función | Usos | Módulos |
|---|---:|---|
| `UI` | 26 | Alfa_Bienvenida, Alfa_Builds, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Mazmorras, Alfa_Mundo y 2 más |
| `UI.GuideLabel` | 15 | Alfa_Nucleo, Alfa_Rutas |
| `UI.LevelRange` | 12 | Alfa_Rutas |
| `UI.GuidePlace` | 6 | Alfa_Rutas |
| `UI.StepSummary` | 6 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Rutas |
| `UI.PlainGoalText` | 5 | Alfa_Rutas |
| `UI.GuideMeta` | 4 | Alfa_Rutas |
| `UI.StepNo` | 4 | Alfa_Rutas |
| `UI.ZoneArt` | 3 | Alfa_Mundo |
| `UI.FitCounts` | 2 | Alfa_Rutas |
| `UI.GoalBar` | 2 | Alfa_Rutas |
| `UI.GoalLine` | 2 | Alfa_Rutas |
| `UI.GoalSubline` | 2 | Alfa_Rutas |
| `UI.GoalText` | 2 | Alfa_Inicio |
| `UI.GroupName` | 2 | Alfa_Rutas |
| `UI.HereText` | 2 | Alfa_Rutas |
| `UI.StepHidden` | 2 | Alfa_Rutas |
| `UI.ClassCard` | 1 | Alfa_Builds |
| `UI.ClassToast` | 1 | Alfa_Mazmorras |
| `UI.GearPick` | 1 | Alfa_Rutas |
| `UI.GuideFrame` | 1 | Alfa_Rutas |
| `UI.Lookup` | 1 | Alfa_Enciclopedia |
| `UI.RouteChoice` | 1 | Alfa_Bienvenida |
| `UI.StepGroups` | 1 | Alfa_Rutas |
| `UI.StepList` | 1 | Alfa_Inicio |
| `UI.current` | 1 | Alfa_Mazmorras |
| `Theme` | 10 | Alfa_Bolsas, Alfa_Comodidades, Alfa_Nucleo |
| `Theme.Contrast` | 6 | Alfa_Nucleo |
| `Theme.ESTILOS_CASA` | 4 | Alfa_Nucleo |
| `Theme.OnChanged` | 4 | Alfa_Nucleo |
| `Theme.Retoque` | 4 | Alfa_Nucleo |
| `Theme.Border` | 3 | Alfa_Comodidades |
| `Theme.Clase` | 2 | Alfa_Nucleo |
| `Theme.Color` | 2 | Alfa_Nucleo |
| `Theme.Escalon` | 2 | Alfa_Nucleo |
| `Theme.EstiloKey` | 2 | Alfa_Nucleo |
| `Theme.FontKey` | 2 | Alfa_Nucleo |
| `Theme.FontSpec` | 2 | Alfa_Nucleo |
| `Theme.Refresh` | 2 | Alfa_Nucleo |
| `Theme.RetextLater` | 2 | Alfa_Nucleo |
| `Theme.SCHEMES` | 2 | Alfa_Nucleo |
| `Theme.ScriptFont` | 2 | Alfa_Nucleo |
| `Theme.Skin` | 2 | Alfa_Comodidades |
| `Theme.TextScale` | 2 | Alfa_Nucleo |
| `Theme.Wash` | 2 | Alfa_Bolsas |
| `Theme._testShowHidden` | 1 | Alfa_Nucleo |
| `Widgets` | 9 | Alfa_Bienvenida, Alfa_Builds, Alfa_Comodidades, Alfa_Nucleo |
| `Widgets.ScrollTo` | 6 | Alfa_Builds, Alfa_Nucleo |
| `Widgets.TOP` | 4 | Alfa_Bienvenida |
| `Widgets.Text` | 3 | Alfa_Comodidades |
| `Widgets.IconButton` | 2 | Alfa_Comodidades |
| `Widgets.SHELL` | 2 | Alfa_Nucleo |
| `Widgets.ShellBody` | 2 | Alfa_Nucleo |
| `Widgets.Tex` | 2 | Alfa_Comodidades |
| `Widgets.Button` | 1 | Alfa_Comodidades |
| `Widgets.Fill` | 1 | Alfa_Comodidades |
| `Widgets.HideTooltip` | 1 | Alfa_Comodidades |
| `Widgets.SetButtonText` | 1 | Alfa_Comodidades |
| `Widgets.Tooltip` | 1 | Alfa_Comodidades |
| `DragLocked` | 2 | Alfa_Bienvenida |

### Núcleo del motor (eventos, ajustes, tiempos, comandos)

| Función | Usos | Módulos |
|---|---:|---|
| `Gamepad.Bind` | 2 | Alfa_Nucleo |
| `Gamepad.Capture` | 2 | Alfa_Nucleo |
| `Gamepad.ChordAllowed` | 2 | Alfa_Nucleo |
| `Gamepad.ConflictText` | 2 | Alfa_Nucleo |
| `Gamepad.IsCapturing` | 2 | Alfa_Nucleo |
| `Gamepad.KeyText` | 2 | Alfa_Nucleo |
| `Gamepad.UpdateDriver` | 2 | Alfa_Nucleo |
| `Gamepad.WhoUses` | 2 | Alfa_Nucleo |
| `Gamepad` | 1 | Alfa_Nucleo |
| `Gamepad.StopCapture` | 1 | Alfa_Nucleo |
| `Gamepad.Unbind` | 1 | Alfa_Nucleo |
| `L` | 14 | Alfa_Comodidades, Alfa_Inicio, Alfa_Mazmorras, Alfa_Rutas |
| `Transit.Now` | 6 | Alfa_Mundo, Alfa_Rutas |
| `Transit` | 2 | Alfa_Mundo, Alfa_Rutas |
| `Transit.Sighted` | 2 | Alfa_Mundo |
| `Transit.decode` | 2 | Alfa_Mundo |
| `Transit.encode` | 2 | Alfa_Mundo |
| `Debug` | 8 | Alfa_Mundo, Alfa_Rutas |
| `Debug.id` | 2 | Alfa_Rutas |
| `Debug.steps` | 2 | Alfa_Rutas |
| `MapCanvas.Watch` | 4 | Alfa_Mundo, Alfa_Recoleccion |
| `MapCanvas` | 2 | Alfa_Mundo, Alfa_Recoleccion |
| `Party.Members` | 4 | Alfa_Rutas |
| `Party` | 1 | Alfa_Rutas |
| `Automation.Keep` | 2 | Alfa_Comodidades |
| `Automation` | 1 | Alfa_Comodidades |
| `Closes.HoldsOffer` | 2 | Alfa_Comodidades |
| `Closes` | 1 | Alfa_Comodidades |
| `Requisitos` | 1 | Alfa_Rutas |
| `Requisitos.Bloqueo` | 1 | Alfa_Rutas |
| `Requisitos.Cadena` | 1 | Alfa_Rutas |
| `Así` | 2 | Alfa_Bienvenida |
| `Blocked` | 2 | Alfa_Bienvenida |
| `Clic` | 2 | Alfa_Bienvenida |
| `La` | 2 | Alfa_Lya |
| `Reemplazar` | 2 | Alfa_Nucleo |
| `TRAVEL_CROSS_CONTINENT` | 2 | Alfa_Rutas |
| `Update` | 1 | Alfa_Inicio |
| `Update.Notice` | 1 | Alfa_Inicio |
| `Empieza` | 1 | Alfa_Builds |
| `FlightTracks` | 1 | Alfa_Mundo |
| `GuideShown` | 1 | Alfa_Inicio |
| `LogFullHold` | 1 | Alfa_Comodidades |
| `Right` | 1 | Alfa_Bienvenida |
| `Shortcut.Ctrl` | 1 | Alfa_Bienvenida |
| `The` | 1 | Alfa_Lya |
| `This` | 1 | Alfa_Bienvenida |
| `version` | 1 | Alfa_Rutas |

### Comodidades del motor

| Función | Usos | Módulos |
|---|---:|---|
| `QoL` | 30 | Alfa_Bolsas, Alfa_Comercio, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya y 2 más |
| `QoL.Marks` | 4 | Alfa_Bolsas |
| `QoL.On` | 4 | Alfa_Bolsas, Alfa_Comercio |
| `QoL.Spells` | 4 | Alfa_Inicio, Alfa_Lya, Alfa_Nucleo, Alfa_Rutas |
| `QoL.Kept` | 3 | Alfa_Bolsas |
| `QoL.Riding` | 3 | Alfa_Enciclopedia, Alfa_Rutas |
| `QoL.Buttons` | 2 | Alfa_Rutas |
| `QoL.CurrentStep` | 2 | Alfa_Rutas |
| `QoL.GetDeathAdvice` | 2 | Alfa_Lya |
| `QoL.Offer` | 2 | Alfa_Bolsas |
| `QoL.Set` | 2 | Alfa_Bolsas |
| `QoL.Shift` | 2 | Alfa_Comercio |
| `QoL.Space` | 2 | Alfa_Inicio |
| `QoL.State` | 2 | Alfa_Lya |
| `QoL.Take` | 2 | Alfa_Bolsas |
| `QoL.Vendor` | 2 | Alfa_Bolsas, Alfa_Comercio |
| `QoL.XP` | 2 | Alfa_Inicio, Alfa_Rutas |
| `QoL.mapa` | 2 | Alfa_Lya, Alfa_Rutas |
| `QoL.sessionXP` | 2 | Alfa_Inicio |
| `QoL.Death` | 1 | Alfa_Lya |
| `QoL.Flight` | 1 | Alfa_Rutas |
| `QoL.Get` | 1 | Alfa_Bolsas |
| `QoL.Junk` | 1 | Alfa_Bolsas |
| `QoL.Protected` | 1 | Alfa_Bolsas |
| `QoL.Rewards` | 1 | Alfa_Comodidades |
| `QoL.Wear` | 1 | Alfa_Bolsas |
| `QoL.choice` | 1 | Alfa_Lya |
| `QoL.corre` | 1 | Alfa_Lya |
| `QoL.maxed` | 1 | Alfa_Inicio |
| `QoL.motor` | 1 | Alfa_Lya |
| `QoL.rate` | 1 | Alfa_Inicio |
| `QoL.timeToLevel` | 1 | Alfa_Inicio |
| `QoL.x` | 1 | Alfa_Rutas |
| `QoL.y` | 1 | Alfa_Rutas |

### Mapas

| Función | Usos | Módulos |
|---|---:|---|
| `Maps` | 21 | Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Mundo, Alfa_Nucleo, Alfa_Recoleccion, Alfa_Rutas |
| `Maps.GetZoneLevels` | 12 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Nucleo, Alfa_Recoleccion, Alfa_Rutas |
| `Maps.LevelColor` | 6 | Alfa_Mundo, Alfa_Nucleo |
| `Maps.Faction` | 4 | Alfa_Mundo |
| `Maps.TaxiNodeByName` | 4 | Alfa_Mundo, Alfa_Rutas |
| `Maps.UnexploredOverlays` | 4 | Alfa_Mundo |
| `Maps.Client` | 3 | Alfa_Comodidades, Alfa_Mundo |
| `Maps.Allowed` | 2 | Alfa_Mundo |
| `Maps.FormatCoords` | 2 | Alfa_Mundo |
| `Maps.FormatLevels` | 2 | Alfa_Mundo |
| `Maps.FormatTime` | 2 | Alfa_Mundo |
| `Maps.GetFlight` | 2 | Alfa_Mundo |
| `Maps.GetFlightFrame` | 2 | Alfa_Comodidades |
| `Maps.RefreshMinimapButton` | 2 | Alfa_Comodidades |

### Equipo

| Función | Usos | Módulos |
|---|---:|---|
| `Gear` | 10 | Alfa_Bienvenida, Alfa_Combate, Alfa_Comercio, Alfa_Curacion, Alfa_Inicio, Alfa_Rutas |
| `Gear.GetSpec` | 10 | Alfa_Bienvenida, Alfa_Combate, Alfa_Curacion, Alfa_Inicio |
| `Gear.IsEnabled` | 6 | Alfa_Inicio, Alfa_Rutas |
| `Gear.QuestPick` | 4 | Alfa_Rutas |
| `Gear.FillsEmptySlot` | 2 | Alfa_Inicio |
| `Gear.GainText` | 2 | Alfa_Rutas |
| `Gear.IsUpgrade` | 2 | Alfa_Inicio |
| `Gear.Bags` | 1 | Alfa_Comercio |

### Raros

| Función | Usos | Módulos |
|---|---:|---|
| `Rares.History` | 6 | Alfa_Enciclopedia, Alfa_Manada |
| `Rares` | 4 | Alfa_Enciclopedia, Alfa_Manada |
| `Rares.Key` | 2 | Alfa_Enciclopedia |
| `Rares.FOUNDER` | 1 | Alfa_Manada |

### Lo que `src/` escribe en el espacio del motor

Funciones o valores que Alfa pone en `A.*` (al quitar Polestar tienen que vivir en otro lado).

| Nombre | Veces |
|---|---:|
| `A.DragLocked` | 2 |
| `A.LogFullHold` | 1 |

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
| `motor/Alfa/Base/Puente.lua` | nuevo de Alfa | 17 |
| `motor/Alfa/Base/Tiempos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Varios.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Core/Reemplazos.lua` | nuevo de Alfa | 8 |
| `motor/Alfa/Interfaz/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosGuia.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosVentanas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TitulosGuia.lua` | nuevo de Alfa | 2 |
| `motor/Alfa/Maps/MinimapButton.lua` | reescribe uno de Polestar | 26 |
| `motor/Alfa/Nav/Alerts.lua` | reescribe uno de Polestar | 77 |
| `motor/Alfa/Nav/Arrow.lua` | reescribe uno de Polestar | 197 |
| `motor/Alfa/Quests/PartyChat.lua` | reescribe uno de Polestar | 19 |
| `motor/Alfa/Rares/Toast.lua` | reescribe uno de Polestar | 64 |
| `motor/Alfa/Theme/Theme.lua` | reescribe uno de Polestar | 6 |
| `motor/Alfa/Theme/Widgets.lua` | reescribe uno de Polestar | 284 |
| `motor/Alfa/UI/Dungeons.lua` | reescribe uno de Polestar | 292 |
| `motor/Alfa/UI/GameMenu.lua` | reescribe uno de Polestar | 9 |
| `motor/Alfa/UI/GuideFrame.lua` | reescribe uno de Polestar | 765 |
| `motor/Alfa/UI/Lookup.lua` | reescribe uno de Polestar | 197 |
| `motor/Alfa/UI/Options.lua` | reescribe uno de Polestar | 237 |
| `motor/Alfa/UI/Picker.lua` | reescribe uno de Polestar | 406 |
| `motor/Alfa/UI/StepList.lua` | reescribe uno de Polestar | 79 |
| `motor/Alfa/UI/Welcome.lua` | reescribe uno de Polestar | 63 |
| `motor/Alfa/UI/WhatsNew.lua` | reescribe uno de Polestar | 60 |

Lo que más usan de `ns`:

| Función | Usos |
|---|---:|
| `ns.T` | 133 |
| `ns.Widgets.Color` | 111 |
| `ns.Theme.Media` | 107 |
| `ns.Widgets.Text` | 92 |
| `ns.Theme.Color` | 55 |
| `ns.Theme.CUT` | 37 |
| `ns.Theme.Wash` | 36 |
| `ns.Nav.RGB` | 34 |
| `ns.Theme.Metric` | 33 |
| `ns.Theme.Accent` | 33 |
| `ns.Widgets.SetButtonText` | 32 |
| `ns.Theme.Skin` | 31 |
| `ns.Widgets.Painter` | 30 |
| `ns.Widgets.Tex` | 30 |
| `ns.Widgets.Button` | 30 |
| `ns.Anim.To` | 29 |
| `ns.Theme.Hex` | 29 |
| `ns.Guides` | 28 |
| `ns.Guides.Get` | 28 |
| `ns.Theme.SkinKey` | 26 |
| `ns.Widgets.ScrollTo` | 25 |
| `ns.Widgets.HideTooltip` | 24 |
| `ns.Widgets.Tooltip` | 23 |
| `ns.Nav` | 22 |
| `ns.Engine` | 22 |
| `ns.Widgets.Divider` | 19 |
| `ns.Widgets.ShowMenu` | 19 |
| `ns.Widgets` | 18 |
| `ns.Compat` | 18 |
| `ns.CharState` | 18 |
| `ns.Theme.CutShape` | 17 |
| `ns.Widgets.Chip` | 17 |
| `ns.Theme` | 16 |
| `ns.Widgets.Hover` | 16 |
| `ns.Widgets.SetChip` | 16 |
| `ns.UI.ShowPicker` | 16 |
| `ns.Guides.List` | 16 |
| `ns.L` | 15 |
| `ns.Widgets.Uncolor` | 15 |
| `ns.Theme.Kit` | 15 |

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
| `Codex.IsLoaded` | 58 |  |
| `Codex.Quest` | 50 | `level`, `start`, `faction`, `end`, `objectives`, `zone`, `choices`, `rewards`, `minLevel`, `xp`, `classes`, `pre`, `preAny`, `races`, `title` |
| `Codex` | 37 |  |
| `Codex.Npc` | 24 | `spawns`, `instance`, `name`, `level`, `elite`, `faction`, `boss`, `rare` |
| `Codex.Item` | 17 | `quality`, `reqLevel`, `sources`, `kind`, `name`, `reqSkill`, `reqSkillRank`, `spell`, `status` |
| `Codex.Load` | 13 |  |
| `Codex.Each` | 10 |  |
| `Codex.Name` | 9 |  |
| `Codex.Object` | 7 | `spawns`, `name` |
| `Codex.Spell` | 5 | `class`, `name`, `cost`, `item`, `kind`, `npc`, `type` |
| `Codex.WithRole` | 5 |  |
| `Codex.Faction` | 4 | `side`, `name` |
| `Codex.Instance` | 4 | `bosses`, `entrance`, `name` |
| `Codex.Preload` | 4 |  |
| `Codex.FollowUps` | 2 |  |
| `Codex.Index` | 2 |  |
| `Codex.Meta` | 2 |  |
| `Codex.NeedGroup` | 2 |  |

### QuestDB

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `QuestDB.IsLoaded` | 20 |  |
| `QuestDB` | 15 |  |
| `QuestDB.QuestRecord` | 9 |  |
| `QuestDB.F` | 8 | `FINISH`, `LEVEL`, `START` |
| `QuestDB.IsRunning` | 6 |  |
| `QuestDB.PlayerContext` | 6 | `level` |
| `QuestDB.GetQuestTitle` | 5 |  |
| `QuestDB.GetQuest` | 4 |  |
| `QuestDB.IsEligible` | 4 |  |
| `QuestDB.Load` | 4 |  |
| `QuestDB.ObjectivesForItem` | 4 |  |
| `QuestDB.CheckAvailable` | 2 |  |
| `QuestDB.EachSpawn` | 2 |  |
| `QuestDB.EntityName` | 2 |  |
| `QuestDB.FollowUps` | 2 |  |
| `QuestDB.GreyLevel` | 2 |  |
| `QuestDB.NameplateIcon` | 2 |  |
| `QuestDB.ObjectivesForNpc` | 2 |  |
| `QuestDB.TimeLimit` | 2 |  |
| `QuestDB.Each` | 1 |  |

### ItemDB

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `ItemDB` | 7 |  |
| `ItemDB.Get` | 6 | `inv`, `ilvl`, `req`, `class`, `subclass`, `allow`, `quality` |
| `ItemDB.ItemName` | 4 |  |
| `ItemDB.Load` | 4 |  |
| `ItemDB.IsLoaded` | 3 |  |
| `ItemDB.Quest` | 2 |  |

### Lookup

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Lookup` | 17 |  |
| `Lookup.Guide` | 15 |  |
| `Lookup.Nearest` | 13 |  |
| `Lookup.QuestBlock` | 13 |  |
| `Lookup.PlayerInfo` | 12 |  |
| `Lookup.Sources` | 11 |  |
| `Lookup.BestSource` | 7 | `detail`, `label`, `whyText`, `available`, `why` |
| `Lookup.ProfessionName` | 6 |  |
| `Lookup.QuestSide` | 4 |  |
| `Lookup.QuestFor` | 3 | `classes` |
| `Lookup.AcceptPre` | 2 |  |
| `Lookup.BuildGuide` | 2 |  |
| `Lookup.CuratedGuide` | 2 |  |
| `Lookup.QuestEnd` | 2 | `npc`, `spawn`, `hostile`, `id`, `name`, `object` |
| `Lookup.Show` | 2 |  |
| `Lookup.SideOK` | 2 |  |
| `Lookup.SpawnZ` | 2 |  |
| `Lookup.Subtitle` | 2 |  |
| `Lookup.lado` | 1 |  |
| `Lookup.serie` | 1 |  |

### Nav

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Nav` | 100 |  |
| `Nav.SetTarget` | 54 |  |
| `Nav.GetTarget` | 53 | `label`, `area`, `r` |
| `Nav.StartTrip` | 28 |  |
| `Nav.GetTravelData` | 14 |  |
| `Nav.nearby` | 13 |  |
| `Nav.travel` | 13 |  |
| `Nav.ReleaseTarget` | 12 |  |
| `Nav.Trip` | 8 | `target` |
| `Nav.EndTrip` | 7 |  |
| `Nav.GetRoute` | 7 |  |
| `Nav.GetTaxiNode` | 6 | `c`, `wx`, `wy` |
| `Nav.TargetOffset` | 6 |  |
| `Nav.clave` | 6 |  |
| `Nav.OtroLugar` | 5 |  |
| `Nav.BackToGuide` | 4 |  |
| `Nav.GetTargetZoneName` | 4 |  |
| `Nav.ResetArrowPosition` | 4 |  |
| `Nav.Ir` | 3 |  |
| `Nav.IsOverride` | 3 |  |
| `Nav.MoveTarget` | 3 |  |
| `Nav.label` | 3 |  |
| `Nav.BoundInn` | 2 |  |
| `Nav.ClearTarget` | 2 |  |
| `Nav.Fits` | 2 |  |
| `Nav.GetKnownTaxiNodes` | 2 |  |
| `Nav.GetTargetWorld` | 2 |  |
| `Nav.IsHeld` | 2 |  |
| `Nav.KeepTarget` | 2 |  |
| `Nav.SayGuideHidden` | 2 |  |
| `Nav.SayHandedOff` | 2 |  |
| `Nav.UnknownTaxiOn` | 2 |  |
| `Nav.name` | 2 |  |
| `Nav.EstimateTravel` | 1 |  |
| `Nav.Find` | 1 |  |
| `Nav.Go` | 1 |  |
| `Nav.HorarioDeLaManada` | 1 |  |
| `Nav.KINDS` | 1 |  |
| `Nav.MEDIA` | 1 |  |
| `Nav.ProfessionName` | 1 |  |
| `Nav.alerts` | 1 |  |
| `Nav.area` | 1 |  |
| `Nav.arrow` | 1 |  |
| `Nav.danger` | 1 |  |
| `Nav.f` | 1 |  |
| `Nav.map` | 1 |  |
| `Nav.x` | 1 |  |
| `Nav.y` | 1 |  |

### Dungeons

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Dungeons` | 17 |  |
| `Dungeons.List` | 10 |  |
| `Dungeons.Get` | 5 |  |
| `Dungeons.BestAt` | 4 |  |
| `Dungeons.EnemyCapital` | 4 |  |
| `Dungeons.HandinPlan` | 4 |  |
| `Dungeons.Load` | 4 |  |
| `Dungeons.ObjectiveText` | 4 |  |
| `Dungeons.Quests` | 4 |  |
| `Dungeons.b` | 4 |  |
| `Dungeons.file` | 4 |  |
| `Dungeons.l` | 4 |  |
| `Dungeons.lift` | 4 |  |
| `Dungeons.r` | 4 |  |
| `Dungeons.t` | 4 |  |
| `Dungeons.Meta` | 3 |  |
| `Dungeons.Art` | 2 |  |
| `Dungeons.Attune` | 2 |  |
| `Dungeons.AttunementState` | 2 | `done`, `left` |
| `Dungeons.Attunements` | 2 |  |
| `Dungeons.EnemyEntrance` | 2 |  |
| `Dungeons.Entrance` | 2 |  |
| `Dungeons.Find` | 2 |  |
| `Dungeons.GuideTo` | 2 |  |
| `Dungeons.GuideToPoint` | 2 |  |
| `Dungeons.HandIn` | 2 |  |
| `Dungeons.HandinText` | 2 |  |
| `Dungeons.PickUp` | 2 |  |
| `Dungeons.PickupPlan` | 2 |  |
| `Dungeons.PlanStops` | 2 |  |
| `Dungeons.Quest` | 2 |  |
| `Dungeons.QuestFor` | 2 |  |
| `Dungeons.QuestXP` | 2 |  |
| `Dungeons.key` | 2 |  |
| `Dungeons.min` | 2 |  |
| `Dungeons.Bosses` | 1 |  |
| `Dungeons.ForMap` | 1 |  |
| `Dungeons.f` | 1 |  |
| `Dungeons.map` | 1 |  |
| `Dungeons.nombre` | 1 |  |
| `Dungeons.x` | 1 |  |
| `Dungeons.y` | 1 |  |

### Guides

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Guides.Get` | 24 | `maxLevel`, `minLevel`, `pitch`, `steps` |
| `Guides` | 16 |  |
| `Guides.GuideMatches` | 8 |  |
| `Guides.List` | 8 |  |
| `Guides.Suggestions` | 4 |  |
| `Guides.CandidateMatches` | 2 |  |
| `Guides.QuestGuides` | 2 |  |
| `Guides.Suggest` | 2 |  |
| `Guides.SuggestSource` | 2 |  |
| `Guides.id` | 2 |  |
| `Guides.title` | 2 |  |
| `Guides.Matches` | 1 |  |
| `Guides.activa` | 1 |  |
| `Guides.category` | 1 |  |
| `Guides.indice` | 1 |  |

### Levels

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Levels` | 9 |  |
| `Levels.Share` | 6 |  |
| `Levels.MAX_LEVEL` | 4 |  |
| `Levels.MobXP` | 4 |  |
| `Levels.LEVEL_XP` | 3 |  |

### Search

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Search` | 6 |  |
| `Search.Query` | 6 |  |
| `Search.Fold` | 4 |  |
| `Search.LocalName` | 2 |  |
| `Search.place` | 2 |  |
| `Search.seg` | 2 |  |
| `Search.find` | 1 |  |
| `Search.por` | 1 |  |

### Names

| Función o tabla | Usos | Campos que lee Alfa |
|---|---:|---|
| `Names.Npc` | 2 |  |
| `Names` | 1 |  |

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

