# Alfa sin Polestar: inventario (fase 1)

Lo arma `python -I tools/sin_polestar.py` (no se edita a mano). Plan: `docs/PLAN-SIN-POLESTAR.md`.
Es un conteo por texto: sirve para ver cuánto falta de una versión a otra, no como lista exacta.

## Resumen

| Qué | Cuántos |
|---|---:|
| Usos del motor desde `src/` (`A.*`, `Alfa.*` y sus alias) | 6293 |
| Usos del motor (`ns.*`) desde los archivos propios de `motor/` | 3522 |
| Parches a archivos de Polestar (`tools/parches.py`: PARCHES + AGREGADOS) | 193 + 3 |
| Archivos de `motor/` que reescriben uno de Polestar | 16 |
| Archivos de `motor/` nuevos de Alfa (pero cargados dentro del motor) | 5 |
| **Total (lo que `prueba.py` dice como «POLESTAR: N usos»)** | **10027** |

## Desde `src/`, por parte del motor

| Parte | Usos |
|---|---:|
| Núcleo del motor (eventos, ajustes, tiempos, comandos) | 2445 |
| Compatibilidad con el cliente | 951 |
| Interfaz del motor | 781 |
| Navegación | 676 |
| Datos | 669 |
| Motor de guías | 423 |
| Equipo | 117 |
| Comodidades del motor | 94 |
| Mapas | 68 |
| Ganchos del motor | 41 |
| Talentos | 15 |
| Raros | 13 |

## Desde `src/`, por módulo

| Módulo | Usos | Lo que más usa |
|---|---:|---|
| Alfa_Rutas | 1901 | Compat 376, Engine 233, Nav 205, Codex 127, RegisterEvent 109 |
| Alfa_Mundo | 684 | Compat 151, Theme 74, Get 70, Pins 66, Nav 50 |
| Alfa_Nucleo | 553 | Get 128, Theme 53, RegisterEvent 51, UI 43, Fire 38 |
| Alfa_Bienvenida | 395 | UI 176, RegisterEvent 25, Get 23, Set 22, On 14 |
| Alfa_Enciclopedia | 360 | Theme 78, Compat 68, Codex 57, Lookup 48, Gear 10 |
| Alfa_Manada | 318 | RegisterEvent 48, After 47, Nav 42, Compat 33, OnLogin 23 |
| Alfa_Inicio | 299 | RegisterEvent 53, Compat 35, Engine 31, After 17, On 16 |
| Alfa_Mazmorras | 278 | Dungeons 84, RegisterEvent 48, Compat 42, After 18, Gear 16 |
| Alfa_Bolsas | 237 | RegisterEvent 91, QoL 27, Gear 24, Theme 23, On 15 |
| Alfa_Lya | 225 | RegisterEvent 71, After 28, On 19, OnLogin 17, QoL 15 |
| Alfa_Comercio | 199 | RegisterEvent 72, Compat 64, QoL 11, Codex 11, On 7 |
| Alfa_Comodidades | 195 | RegisterEvent 31, Compat 27, Theme 21, Hooks 15, Widgets 14 |
| Alfa_Recoleccion | 181 | Compat 62, Nav 30, RegisterEvent 15, CreateFrameUnder 10, Theme 9 |
| Alfa_Builds | 166 | Gear 30, Compat 27, Talents 15, RegisterEvent 12, UI 9 |
| Alfa_Pesca | 106 | RegisterEvent 25, Compat 22, After 18, Codex 10, Pins 5 |
| Alfa_Combate | 105 | RegisterEvent 34, Compat 16, After 13, OnLogin 12, QuestDB 8 |
| Alfa_Curacion | 79 | RegisterEvent 41, Theme 11, After 10, On 6, Compat 3 |
| Alfa_Vista | 12 | RegisterEvent 5, On 3, RegisterCommand 2, OnLogin 1, Get 1 |

## Desde `src/`, por función usada

Agrupado por parte; `Parte` sola = la tabla o el espacio entero (sin función).

### Núcleo del motor (eventos, ajustes, tiempos, comandos)

| Función | Usos | Módulos |
|---|---:|---|
| `RegisterEvent` | 755 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades y 12 más |
| `Get` | 294 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comodidades, Alfa_Enciclopedia y 8 más |
| `Get.color` | 7 | Alfa_Nucleo |
| `Get.borde` | 4 | Alfa_Nucleo |
| `Get.clave` | 3 | Alfa_Nucleo |
| `Get.emblema` | 3 | Alfa_Nucleo |
| `Get.fondo` | 3 | Alfa_Nucleo |
| `Get.nivel` | 3 | Alfa_Lya |
| `Get.sonido` | 3 | Alfa_Nucleo |
| `Get.alfaBorde` | 2 | Alfa_Nucleo |
| `Get.alfaFondo` | 2 | Alfa_Nucleo |
| `Get.esquina` | 2 | Alfa_Nucleo |
| `Get.adorno` | 1 | Alfa_Nucleo |
| `Get.cabecera` | 1 | Alfa_Nucleo |
| `Get.cabeceraIzq` | 1 | Alfa_Nucleo |
| `Get.cambios` | 1 | Alfa_Lya |
| `Get.estandarte` | 1 | Alfa_Nucleo |
| `Get.letra` | 1 | Alfa_Nucleo |
| `Get.lista` | 1 | Alfa_Lya |
| `Get.metal` | 1 | Alfa_Nucleo |
| `Get.texto` | 1 | Alfa_Lya |
| `After` | 246 | Alfa_Bienvenida, Alfa_Builds, Alfa_Combate, Alfa_Comodidades, Alfa_Curacion, Alfa_Inicio y 7 más |
| `After.ClearAllPoints` | 1 | Alfa_Rutas |
| `After.Halo` | 1 | Alfa_Rutas |
| `After.Late` | 1 | Alfa_Rutas |
| `After.SetFrameLevel` | 1 | Alfa_Rutas |
| `After.SetParent` | 1 | Alfa_Rutas |
| `After.SetPoint` | 1 | Alfa_Rutas |
| `After.Show` | 1 | Alfa_Rutas |
| `After.Texto` | 1 | Alfa_Rutas |
| `On` | 223 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades y 12 más |
| `OnLogin` | 150 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades y 11 más |
| `Set` | 112 | Alfa_Bienvenida, Alfa_Builds, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya, Alfa_Manada y 4 más |
| `Fire` | 97 | Alfa_Bienvenida, Alfa_Builds, Alfa_Comercio, Alfa_Curacion, Alfa_Enciclopedia, Alfa_Inicio y 5 más |
| `RegisterCommand` | 91 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades y 12 más |
| `RegisterDefaults` | 89 | Alfa_Bienvenida, Alfa_Comodidades, Alfa_Inicio, Alfa_Lya, Alfa_Manada, Alfa_Mazmorras y 3 más |
| `Hidden` | 51 | Alfa_Bienvenida, Alfa_Combate, Alfa_Comodidades, Alfa_Inicio, Alfa_Lya, Alfa_Mundo y 3 más |
| `Print` | 26 | Alfa_Nucleo, Alfa_Rutas |
| `DB` | 20 | Alfa_Bienvenida, Alfa_Combate, Alfa_Mundo, Alfa_Nucleo |
| `DB.settings` | 1 | Alfa_Nucleo |
| `GetDefault` | 21 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Lya, Alfa_Mundo, Alfa_Nucleo |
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
| `RunCommand` | 19 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Nucleo, Alfa_Rutas |
| `IsLoggedIn` | 16 | Alfa_Comodidades, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `L` | 14 | Alfa_Comodidades, Alfa_Inicio, Alfa_Mazmorras, Alfa_Rutas |
| `Transit.Now` | 6 | Alfa_Mundo, Alfa_Rutas |
| `Transit` | 2 | Alfa_Mundo, Alfa_Rutas |
| `Transit.Sighted` | 2 | Alfa_Mundo |
| `Transit.decode` | 2 | Alfa_Mundo |
| `Transit.encode` | 2 | Alfa_Mundo |
| `Debug` | 8 | Alfa_Mundo, Alfa_Rutas |
| `Debug.id` | 2 | Alfa_Rutas |
| `Debug.steps` | 2 | Alfa_Rutas |
| `Safe` | 12 | Alfa_Bolsas, Alfa_Lya, Alfa_Manada, Alfa_Mundo, Alfa_Pesca, Alfa_Recoleccion |
| `PlaySound` | 11 | Alfa_Builds, Alfa_Combate, Alfa_Lya, Alfa_Nucleo |
| `version` | 9 | Alfa_Bienvenida, Alfa_Manada, Alfa_Nucleo, Alfa_Rutas |
| `UnregisterEvent` | 7 | Alfa_Pesca, Alfa_Recoleccion, Alfa_Rutas |
| `IsNewAccount` | 6 | Alfa_Bienvenida, Alfa_Comodidades, Alfa_Nucleo |
| `MapCanvas.Watch` | 4 | Alfa_Mundo, Alfa_Recoleccion |
| `MapCanvas` | 2 | Alfa_Mundo, Alfa_Recoleccion |
| `Quoted` | 6 | Alfa_Mazmorras, Alfa_Rutas |
| `loadClock.last` | 2 | Alfa_Bienvenida |
| `loadClock.start` | 2 | Alfa_Bienvenida |
| `loadClock` | 1 | Alfa_Bienvenida |
| `loadClock.login` | 1 | Alfa_Bienvenida |
| `DiscordURL` | 5 | Alfa_Bienvenida, Alfa_Manada |
| `Party.Members` | 4 | Alfa_Rutas |
| `Party` | 1 | Alfa_Rutas |
| `Automation.Keep` | 2 | Alfa_Comodidades |
| `Automation` | 1 | Alfa_Comodidades |
| `Closes.HoldsOffer` | 2 | Alfa_Comodidades |
| `Closes` | 1 | Alfa_Comodidades |
| `Requisitos` | 1 | Alfa_Rutas |
| `Requisitos.Bloqueo` | 1 | Alfa_Rutas |
| `Requisitos.Cadena` | 1 | Alfa_Rutas |
| `SetHidden` | 3 | Alfa_Bienvenida |
| `StandingName` | 3 | Alfa_Enciclopedia, Alfa_Rutas |
| `Así` | 2 | Alfa_Bienvenida |
| `Blocked` | 2 | Alfa_Bienvenida |
| `Clic` | 2 | Alfa_Bienvenida |
| `DesviosDeMensajes` | 1 | Alfa_Nucleo |
| `DesviosDeMensajes.SHOW_REPORT` | 1 | Alfa_Nucleo |
| `HideKeepsArrow` | 2 | Alfa_Bienvenida |
| `La` | 2 | Alfa_Lya |
| `NoteError` | 2 | Alfa_Bolsas |
| `QualityName` | 2 | Alfa_Enciclopedia |
| `Reemplazar` | 2 | Alfa_Nucleo |
| `SafeCall` | 2 | Alfa_Recoleccion |
| `TRAVEL_CROSS_CONTINENT` | 2 | Alfa_Rutas |
| `UIParent` | 2 | Alfa_Nucleo, Alfa_Recoleccion |
| `Update` | 1 | Alfa_Inicio |
| `Update.Notice` | 1 | Alfa_Inicio |
| `stage` | 2 | Alfa_Bienvenida |
| `Empieza` | 1 | Alfa_Builds |
| `FlightTracks` | 1 | Alfa_Mundo |
| `GuideShown` | 1 | Alfa_Inicio |
| `LogFullHold` | 1 | Alfa_Comodidades |
| `PlaySoundFile` | 1 | Alfa_Bienvenida |
| `Puerta` | 1 | Alfa_Nucleo |
| `Right` | 1 | Alfa_Bienvenida |
| `Shortcut.Ctrl` | 1 | Alfa_Bienvenida |
| `The` | 1 | Alfa_Lya |
| `This` | 1 | Alfa_Bienvenida |

### Compatibilidad con el cliente

| Función | Usos | Módulos |
|---|---:|---|
| `Compat` | 187 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades y 11 más |
| `Compat.MapToWorld` | 52 | Alfa_Comercio, Alfa_Manada, Alfa_Mundo, Alfa_Pesca, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.GetLogQuests` | 49 | Alfa_Comodidades, Alfa_Rutas |
| `Compat.IsQuestReadyForTurnIn` | 46 | Alfa_Inicio, Alfa_Rutas |
| `Compat.IsOnQuest` | 38 | Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Rutas |
| `Compat.GetSkillRank` | 36 | Alfa_Comercio, Alfa_Curacion, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya, Alfa_Mundo y 3 más |
| `Compat.GetPlayerInfo` | 33 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Mazmorras, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.GetPlayerWorldPosition` | 27 | Alfa_Comercio, Alfa_Comodidades, Alfa_Mundo, Alfa_Pesca, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.IsQuestCompleted` | 25 | Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Rutas |
| `Compat.Readable` | 22 | Alfa_Builds, Alfa_Comodidades, Alfa_Rutas |
| `Compat.UnitFullName` | 18 | Alfa_Comodidades, Alfa_Manada, Alfa_Mundo, Alfa_Rutas |
| `Compat.IsInInstance` | 16 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Mazmorras, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.IsSecret` | 16 | Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Mundo |
| `Compat.RequestItem` | 15 | Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Nucleo, Alfa_Pesca, Alfa_Recoleccion y 1 más |
| `Compat.SpellIcon` | 15 | Alfa_Builds, Alfa_Combate, Alfa_Inicio, Alfa_Recoleccion |
| `Compat.GetItemCount` | 13 | Alfa_Enciclopedia, Alfa_Inicio, Alfa_Rutas |
| `Compat.GetItemName` | 12 | Alfa_Builds, Alfa_Comercio, Alfa_Mazmorras, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.MapName` | 12 | Alfa_Enciclopedia, Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.SKILL_LINES` | 12 | Alfa_Mundo, Alfa_Rutas |
| `Compat.GetMapName` | 11 | Alfa_Builds, Alfa_Comercio, Alfa_Inicio, Alfa_Lya, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.GetPlayerMapPosition` | 11 | Alfa_Enciclopedia, Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.IsPlayerSpell` | 11 | Alfa_Combate, Alfa_Comercio, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Pesca |
| `Compat.IsOnTaxi` | 8 | Alfa_Comodidades, Alfa_Inicio, Alfa_Mundo, Alfa_Rutas |
| `Compat.IsSpellKnown` | 8 | Alfa_Combate, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio |
| `Compat.ItemLink` | 8 | Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Nucleo |
| `Compat.faction` | 8 | Alfa_Inicio, Alfa_Mundo, Alfa_Recoleccion |
| `Compat.level` | 8 | Alfa_Mundo, Alfa_Recoleccion, Alfa_Rutas |
| `Compat.map` | 8 | Alfa_Mundo, Alfa_Rutas |
| `Compat.nombre` | 8 | Alfa_Comercio, Alfa_Manada, Alfa_Mundo, Alfa_Pesca |
| `Compat.GetQuestObjectives` | 7 | Alfa_Rutas |
| `Compat.Now` | 7 | Alfa_Comercio, Alfa_Enciclopedia, Alfa_Manada, Alfa_Mazmorras |
| `Compat.SenderIsMe` | 7 | Alfa_Lya, Alfa_Manada, Alfa_Mundo, Alfa_Rutas |
| `Compat.orden` | 7 | Alfa_Rutas |
| `Compat.CanOpenWorldMap` | 6 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Recoleccion |
| `Compat.GetPlayerFaction` | 6 | Alfa_Comercio, Alfa_Enciclopedia, Alfa_Mazmorras |
| `Compat.GetQuestLevel` | 6 | Alfa_Rutas |
| `Compat.GetUnitZone` | 6 | Alfa_Mundo, Alfa_Recoleccion |
| `Compat.IsQuestFailed` | 6 | Alfa_Rutas |
| `Compat.IsQuestTrivial` | 6 | Alfa_Enciclopedia, Alfa_Rutas |
| `Compat.lista` | 6 | Alfa_Rutas |
| `Compat.GetQuestTitle` | 5 | Alfa_Rutas |
| `Compat.GetSkillLineName` | 5 | Alfa_Recoleccion, Alfa_Rutas |
| `Compat.GetSpellCooldown` | 5 | Alfa_Combate |
| `Compat.ItemIcon` | 5 | Alfa_Inicio, Alfa_Mazmorras, Alfa_Recoleccion |
| `Compat.clase` | 5 | Alfa_Comercio |
| `Compat.clave` | 5 | Alfa_Manada |
| `Compat.GetFactionStanding` | 4 | Alfa_Rutas |
| `Compat.GetLogCap` | 4 | Alfa_Comodidades, Alfa_Rutas |
| `Compat.OpenWorldMap` | 4 | Alfa_Enciclopedia, Alfa_Mundo, Alfa_Recoleccion |
| `Compat.SenderName` | 4 | Alfa_Mundo, Alfa_Rutas |
| `Compat.SpellLink` | 4 | Alfa_Builds |
| `Compat.WorldToMap` | 4 | Alfa_Mundo, Alfa_Recoleccion |
| `Compat.calidad` | 4 | Alfa_Comercio |
| `Compat.class` | 4 | Alfa_Mundo |
| `Compat.instructor` | 4 | Alfa_Enciclopedia |
| `Compat.vendedor` | 4 | Alfa_Enciclopedia |
| `Compat.venta` | 4 | Alfa_Comercio |
| `Compat.GetUnitMapPosition` | 3 | Alfa_Manada, Alfa_Mundo |
| `Compat.n` | 3 | Alfa_Rutas |
| `Compat.seq` | 3 | Alfa_Rutas |
| `Compat.AddOnPresent` | 2 | Alfa_Bolsas |
| `Compat.GetAreaName` | 2 | Alfa_Mundo |
| `Compat.GetMoney` | 2 | Alfa_Enciclopedia |
| `Compat.GetNpcID` | 2 | Alfa_Combate |
| `Compat.GetPlayerFacing` | 2 | Alfa_Mundo |
| `Compat.IsShiftKeyDown` | 2 | Alfa_Comodidades |
| `Compat.ObjectiveLabel` | 2 | Alfa_Rutas |
| `Compat.Supports` | 2 | Alfa_Rutas |
| `Compat.alcanza` | 2 | Alfa_Pesca |
| `Compat.dentro` | 2 | Alfa_Rutas |
| `Compat.elite` | 2 | Alfa_Mundo |
| `Compat.faccion` | 2 | Alfa_Enciclopedia |
| `Compat.hechas` | 2 | Alfa_Rutas |
| `Compat.ligado` | 2 | Alfa_Comercio |
| `Compat.link` | 2 | Alfa_Comercio |
| `Compat.nivel` | 2 | Alfa_Comercio |
| `Compat.rare` | 2 | Alfa_Mundo |
| `Compat.roles` | 2 | Alfa_Mundo |
| `Compat.spawns` | 2 | Alfa_Mundo |
| `Compat.subclase` | 2 | Alfa_Comercio |
| `Compat.x` | 2 | Alfa_Mundo |
| `Compat.xp` | 2 | Alfa_Rutas |
| `Compat.y` | 2 | Alfa_Mundo |
| `Compat.yardas` | 2 | Alfa_Mundo |
| `Compat.GetBindLocation` | 1 | Alfa_Rutas |
| `Compat.GetInstanceMapID` | 1 | Alfa_Mazmorras |
| `Compat.GetItemQuality` | 1 | Alfa_Mazmorras |
| `Compat.boss` | 1 | Alfa_Mundo |
| `Compat.f` | 1 | Alfa_Mundo |
| `Compat.gsub` | 1 | Alfa_Comercio |
| `Compat.icono` | 1 | Alfa_Pesca |
| `Compat.id` | 1 | Alfa_Bienvenida |
| `Compat.instance` | 1 | Alfa_Mundo |
| `Compat.jefes` | 1 | Alfa_Mazmorras |
| `Compat.levelMax` | 1 | Alfa_Mundo |
| `Compat.match` | 1 | Alfa_Comercio |
| `Compat.name` | 1 | Alfa_Mundo |
| `Compat.nodo` | 1 | Alfa_Mundo |
| `Compat.tenue` | 1 | Alfa_Enciclopedia |
| `Compat.z` | 1 | Alfa_Mundo |
| `Compat.zona` | 1 | Alfa_Mundo |

### Interfaz del motor

| Función | Usos | Módulos |
|---|---:|---|
| `UI` | 62 | Alfa_Bienvenida, Alfa_Builds, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya y 5 más |
| `UI.Options` | 32 | Alfa_Bienvenida, Alfa_Builds, Alfa_Lya, Alfa_Manada, Alfa_Nucleo, Alfa_Rutas |
| `UI.GuideLabel` | 15 | Alfa_Nucleo, Alfa_Rutas |
| `UI.page` | 13 | Alfa_Bienvenida |
| `UI.IsShown` | 12 | Alfa_Bienvenida |
| `UI.LevelRange` | 12 | Alfa_Rutas |
| `UI.Search` | 11 | Alfa_Bienvenida |
| `UI.Select` | 9 | Alfa_Bienvenida |
| `UI.ShowCopy` | 8 | Alfa_Bienvenida, Alfa_Comodidades, Alfa_Manada |
| `UI.PagesOf` | 7 | Alfa_Bienvenida |
| `UI.GuidePlace` | 6 | Alfa_Rutas |
| `UI.RefreshNav` | 6 | Alfa_Bienvenida, Alfa_Nucleo |
| `UI.StepSummary` | 6 | Alfa_Bienvenida, Alfa_Inicio, Alfa_Rutas |
| `UI.HookScript` | 5 | Alfa_Bienvenida |
| `UI.PlainGoalText` | 5 | Alfa_Rutas |
| `UI.GuideMeta` | 4 | Alfa_Rutas |
| `UI.PageLabel` | 4 | Alfa_Bienvenida |
| `UI.SetQuery` | 4 | Alfa_Bienvenida |
| `UI.StepNo` | 4 | Alfa_Rutas |
| `UI.Title` | 4 | Alfa_Bienvenida |
| `UI.frame` | 4 | Alfa_Bienvenida, Alfa_Nucleo |
| `UI.AJUSTES` | 3 | Alfa_Bienvenida |
| `UI.GetHeight` | 3 | Alfa_Bienvenida |
| `UI.Nav` | 3 | Alfa_Bienvenida |
| `UI.SECCIONES` | 3 | Alfa_Bienvenida |
| `UI.SetHeight` | 3 | Alfa_Bienvenida |
| `UI.ZoneArt` | 3 | Alfa_Mundo |
| `UI.psLyaHelp` | 3 | Alfa_Bienvenida |
| `UI.BodyWidth` | 2 | Alfa_Bienvenida |
| `UI.ClassCard` | 2 | Alfa_Builds, Alfa_Inicio |
| `UI.ClearAllPoints` | 2 | Alfa_Bienvenida |
| `UI.ControlDe` | 2 | Alfa_Bienvenida |
| `UI.FitCounts` | 2 | Alfa_Rutas |
| `UI.GetFrameLevel` | 2 | Alfa_Bienvenida |
| `UI.GetScale` | 2 | Alfa_Bienvenida |
| `UI.GoalBar` | 2 | Alfa_Rutas |
| `UI.GoalLine` | 2 | Alfa_Rutas |
| `UI.GoalSubline` | 2 | Alfa_Rutas |
| `UI.GoalText` | 2 | Alfa_Inicio |
| `UI.GroupName` | 2 | Alfa_Rutas |
| `UI.HereText` | 2 | Alfa_Rutas |
| `UI.MapName` | 2 | Alfa_Builds |
| `UI.PageHead` | 2 | Alfa_Bienvenida |
| `UI.Pages` | 2 | Alfa_Bienvenida |
| `UI.PillRow` | 2 | Alfa_Bienvenida |
| `UI.SearchPages` | 2 | Alfa_Bienvenida |
| `UI.SectionOf` | 2 | Alfa_Nucleo |
| `UI.SetMaxResize` | 2 | Alfa_Bienvenida |
| `UI.SetMinResize` | 2 | Alfa_Bienvenida |
| `UI.SetPoint` | 2 | Alfa_Bienvenida |
| `UI.SetResizable` | 2 | Alfa_Bienvenida |
| `UI.SetResizeBounds` | 2 | Alfa_Bienvenida |
| `UI.StartSizing` | 2 | Alfa_Bienvenida |
| `UI.StepHidden` | 2 | Alfa_Rutas |
| `UI.alfaRecorrido` | 2 | Alfa_Bienvenida |
| `UI.alfaVentana` | 2 | Alfa_Bienvenida |
| `UI.sectionButtons` | 2 | Alfa_Bienvenida |
| `UI.Body` | 1 | Alfa_Bienvenida |
| `UI.ClassToast` | 1 | Alfa_Mazmorras |
| `UI.Footer` | 1 | Alfa_Bienvenida |
| `UI.GearPick` | 1 | Alfa_Rutas |
| `UI.GetFrameStrata` | 1 | Alfa_Bienvenida |
| `UI.GetLeft` | 1 | Alfa_Bienvenida |
| `UI.GetTop` | 1 | Alfa_Bienvenida |
| `UI.GetWidth` | 1 | Alfa_Bienvenida |
| `UI.GuideFrame` | 1 | Alfa_Rutas |
| `UI.Header` | 1 | Alfa_Bienvenida |
| `UI.Lookup` | 1 | Alfa_Enciclopedia |
| `UI.Main` | 1 | Alfa_Bienvenida |
| `UI.RouteChoice` | 1 | Alfa_Bienvenida |
| `UI.Scroll` | 1 | Alfa_Bienvenida |
| `UI.SelectSection` | 1 | Alfa_Bienvenida |
| `UI.ShowOptions` | 1 | Alfa_Bienvenida |
| `UI.SinResultados` | 1 | Alfa_Bienvenida |
| `UI.StepGroups` | 1 | Alfa_Rutas |
| `UI.StepList` | 1 | Alfa_Inicio |
| `UI.StopMovingOrSizing` | 1 | Alfa_Bienvenida |
| `UI.TabRow` | 1 | Alfa_Bienvenida |
| `UI.current` | 1 | Alfa_Mazmorras |
| `UI.psPillLeft` | 1 | Alfa_Bienvenida |
| `UI.results` | 1 | Alfa_Bienvenida |
| `UI.view` | 1 | Alfa_Bienvenida |
| `Theme` | 56 | Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Comodidades, Alfa_Curacion y 8 más |
| `Theme.Color` | 39 | Alfa_Bolsas, Alfa_Comodidades, Alfa_Manada, Alfa_Mazmorras, Alfa_Mundo, Alfa_Nucleo y 1 más |
| `Theme.OnChanged` | 14 | Alfa_Comodidades, Alfa_Mundo, Alfa_Nucleo |
| `Theme.Legible` | 13 | Alfa_Bolsas, Alfa_Builds, Alfa_Comercio, Alfa_Enciclopedia, Alfa_Manada, Alfa_Mazmorras y 1 más |
| `Theme.type` | 13 | Alfa_Enciclopedia |
| `Theme.FontSpec` | 12 | Alfa_Bolsas, Alfa_Mundo, Alfa_Nucleo, Alfa_Recoleccion |
| `Theme.Media` | 12 | Alfa_Bolsas, Alfa_Combate, Alfa_Comodidades, Alfa_Inicio, Alfa_Manada, Alfa_Recoleccion |
| `Theme.Accent` | 11 | Alfa_Bolsas, Alfa_Comodidades, Alfa_Manada, Alfa_Mundo, Alfa_Recoleccion |
| `Theme.ClassColor` | 11 | Alfa_Bolsas, Alfa_Comodidades, Alfa_Manada, Alfa_Mundo |
| `Theme.map` | 9 | Alfa_Enciclopedia |
| `Theme.Contrast` | 8 | Alfa_Nucleo |
| `Theme.SetFace` | 8 | Alfa_Mundo, Alfa_Recoleccion |
| `Theme.label` | 8 | Alfa_Enciclopedia |
| `Theme.Font` | 6 | Alfa_Curacion |
| `Theme.chance` | 6 | Alfa_Enciclopedia |
| `Theme.x` | 6 | Alfa_Enciclopedia |
| `Theme.SetOutline` | 5 | Alfa_Curacion, Alfa_Mundo |
| `Theme.ESTILOS_CASA` | 4 | Alfa_Nucleo |
| `Theme.Pixel` | 4 | Alfa_Bolsas, Alfa_Nucleo |
| `Theme.Retoque` | 4 | Alfa_Nucleo |
| `Theme.kind` | 4 | Alfa_Enciclopedia |
| `Theme.travel` | 4 | Alfa_Enciclopedia |
| `Theme.y` | 4 | Alfa_Enciclopedia |
| `Theme.Border` | 3 | Alfa_Comodidades |
| `Theme.price` | 3 | Alfa_Enciclopedia |
| `Theme.Clase` | 2 | Alfa_Nucleo |
| `Theme.Escalon` | 2 | Alfa_Nucleo |
| `Theme.EstiloKey` | 2 | Alfa_Nucleo |
| `Theme.FontKey` | 2 | Alfa_Nucleo |
| `Theme.Hex` | 2 | Alfa_Comercio, Alfa_Comodidades |
| `Theme.Luminance` | 2 | Alfa_Nucleo |
| `Theme.Refresh` | 2 | Alfa_Nucleo |
| `Theme.RetextLater` | 2 | Alfa_Nucleo |
| `Theme.SCHEMES` | 2 | Alfa_Nucleo |
| `Theme.ScriptFont` | 2 | Alfa_Nucleo |
| `Theme.Skin` | 2 | Alfa_Comodidades |
| `Theme.TextScale` | 2 | Alfa_Nucleo |
| `Theme.Wash` | 2 | Alfa_Bolsas |
| `Theme.f` | 2 | Alfa_Enciclopedia |
| `Theme.guideable` | 2 | Alfa_Enciclopedia |
| `Theme.id` | 2 | Alfa_Enciclopedia |
| `Theme.instance` | 2 | Alfa_Enciclopedia |
| `Theme.nivel` | 2 | Alfa_Enciclopedia |
| `Theme.nombre` | 2 | Alfa_Bolsas |
| `Theme.src` | 2 | Alfa_Enciclopedia |
| `Theme._testShowHidden` | 1 | Alfa_Nucleo |
| `Theme.available` | 1 | Alfa_Enciclopedia |
| `Theme.clave` | 1 | Alfa_Enciclopedia |
| `Theme.hostile` | 1 | Alfa_Enciclopedia |
| `Theme.texto` | 1 | Alfa_Enciclopedia |
| `Theme.visto` | 1 | Alfa_Bolsas |
| `Theme.why` | 1 | Alfa_Enciclopedia |
| `Theme.zone` | 1 | Alfa_Enciclopedia |
| `Widgets` | 12 | Alfa_Bienvenida, Alfa_Builds, Alfa_Comodidades, Alfa_Mundo, Alfa_Nucleo |
| `Widgets.SHELL` | 6 | Alfa_Bienvenida, Alfa_Nucleo |
| `Widgets.ScrollTo` | 6 | Alfa_Builds, Alfa_Nucleo |
| `Widgets.Text` | 5 | Alfa_Comodidades, Alfa_Mundo |
| `Widgets.TOP` | 4 | Alfa_Bienvenida |
| `Widgets.IconButton` | 2 | Alfa_Comodidades |
| `Widgets.ShellBody` | 2 | Alfa_Nucleo |
| `Widgets.Tex` | 2 | Alfa_Comodidades |
| `Widgets.Button` | 1 | Alfa_Comodidades |
| `Widgets.Color` | 1 | Alfa_Mundo |
| `Widgets.Fill` | 1 | Alfa_Comodidades |
| `Widgets.HideTooltip` | 1 | Alfa_Comodidades |
| `Widgets.SetButtonText` | 1 | Alfa_Comodidades |
| `Widgets.Tooltip` | 1 | Alfa_Comodidades |
| `GamepadUI` | 23 | Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comodidades, Alfa_Manada, Alfa_Mundo y 3 más |
| `DragLocked` | 17 | Alfa_Bienvenida, Alfa_Comodidades, Alfa_Inicio, Alfa_Lya, Alfa_Nucleo, Alfa_Pesca y 1 más |
| `CloseOnEscape` | 12 | Alfa_Bolsas, Alfa_Mundo, Alfa_Nucleo, Alfa_Rutas |
| `CreateFrameUnder` | 5 | Alfa_Combate, Alfa_Mundo, Alfa_Recoleccion |
| `CreateFrameUnder.ClearAllPoints` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.IsShown` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.SetAlpha` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.SetPoint` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.Show` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.psI` | 1 | Alfa_Recoleccion |
| `CreateFrameUnder.psIdx` | 1 | Alfa_Recoleccion |
| `RegisterOptions` | 12 | Alfa_Comodidades, Alfa_Mazmorras, Alfa_Nucleo, Alfa_Rutas |
| `Anim.To` | 4 | Alfa_Bolsas, Alfa_Mazmorras |
| `Anim` | 2 | Alfa_Bolsas, Alfa_Mazmorras |
| `Anim.FAST` | 2 | Alfa_Bolsas, Alfa_Mazmorras |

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
| `PlayerPoint` | 59 | Alfa_Enciclopedia, Alfa_Mazmorras, Alfa_Rutas |
| `PlayerPoint.nivel` | 7 | Alfa_Rutas |
| `PlayerPoint.oro` | 5 | Alfa_Rutas |
| `PlayerPoint.pos` | 3 | Alfa_Rutas |
| `PlayerPoint.slot` | 3 | Alfa_Rutas |
| `PlayerPoint.usadas` | 3 | Alfa_Rutas |
| `PlayerPoint.xp` | 3 | Alfa_Rutas |
| `PlayerPoint.real` | 2 | Alfa_Rutas |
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
| `SetHideKeepsArrow` | 7 | Alfa_Bienvenida |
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
| `QuestDB.IsLoaded` | 22 | Alfa_Inicio, Alfa_Rutas |
| `QuestDB` | 15 | Alfa_Bolsas, Alfa_Combate, Alfa_Inicio, Alfa_Mundo, Alfa_Rutas |
| `QuestDB.QuestRecord` | 12 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.F` | 10 | Alfa_Rutas |
| `QuestDB.IsRunning` | 6 | Alfa_Bolsas, Alfa_Combate |
| `QuestDB.PlayerContext` | 6 | Alfa_Rutas |
| `QuestDB.GetQuestTitle` | 5 | Alfa_Bolsas, Alfa_Mundo, Alfa_Rutas |
| `QuestDB.IsEligible` | 5 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.GetQuest` | 4 | Alfa_Rutas |
| `QuestDB.GreyLevel` | 4 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.Load` | 4 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.ObjectivesForItem` | 4 | Alfa_Bolsas |
| `QuestDB.EachSpawn` | 3 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.CheckAvailable` | 2 | Alfa_Rutas |
| `QuestDB.Each` | 2 | Alfa_Mundo, Alfa_Rutas |
| `QuestDB.EntityName` | 2 | Alfa_Rutas |
| `QuestDB.FollowUps` | 2 | Alfa_Rutas |
| `QuestDB.NameplateIcon` | 2 | Alfa_Combate |
| `QuestDB.ObjectivesForNpc` | 2 | Alfa_Combate |
| `QuestDB.TimeLimit` | 2 | Alfa_Rutas |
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
| `Engine.spawns` | 2 | Alfa_Rutas |
| `Engine.HacerLugar` | 1 | Alfa_Rutas |
| `Engine.MAX_TABS` | 1 | Alfa_Rutas |
| `Engine.nombre` | 1 | Alfa_Rutas |
| `Engine.npc` | 1 | Alfa_Rutas |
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

### Equipo

| Función | Usos | Módulos |
|---|---:|---|
| `Gear` | 27 | Alfa_Bienvenida, Alfa_Bolsas, Alfa_Builds, Alfa_Combate, Alfa_Comercio, Alfa_Curacion y 4 más |
| `Gear.GetSpec` | 12 | Alfa_Bienvenida, Alfa_Builds, Alfa_Combate, Alfa_Curacion, Alfa_Inicio |
| `Gear.IsEnabled` | 12 | Alfa_Bolsas, Alfa_Inicio, Alfa_Mazmorras, Alfa_Rutas |
| `Gear.GetPlayer` | 8 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Mazmorras |
| `Gear.Scales` | 8 | Alfa_Builds |
| `Gear.Usability` | 8 | Alfa_Builds, Alfa_Enciclopedia, Alfa_Mazmorras |
| `Gear.GetItemInfo` | 7 | Alfa_Bolsas, Alfa_Builds, Alfa_Mazmorras |
| `Gear.CompareToEquipped` | 6 | Alfa_Bolsas, Alfa_Mazmorras |
| `Gear.IsUpgrade` | 6 | Alfa_Bolsas, Alfa_Inicio, Alfa_Mazmorras |
| `Gear.GainText` | 4 | Alfa_Bolsas, Alfa_Rutas |
| `Gear.QuestPick` | 4 | Alfa_Rutas |
| `Gear.Bags` | 3 | Alfa_Bolsas, Alfa_Comercio |
| `Gear.FillsEmptySlot` | 2 | Alfa_Inicio |
| `Gear.PROFICIENCY` | 2 | Alfa_Mazmorras |
| `Gear.ScoreWith` | 2 | Alfa_Builds |
| `Gear.SlotName` | 2 | Alfa_Builds |
| `Gear.WeightsFor` | 2 | Alfa_Builds |
| `Gear.GetWeights` | 1 | Alfa_Bolsas |
| `Gear.ScoreItem` | 1 | Alfa_Mazmorras |

### Comodidades del motor

| Función | Usos | Módulos |
|---|---:|---|
| `QoL` | 34 | Alfa_Bolsas, Alfa_Comercio, Alfa_Comodidades, Alfa_Enciclopedia, Alfa_Inicio, Alfa_Lya y 2 más |
| `QoL.On` | 6 | Alfa_Bolsas, Alfa_Comercio |
| `QoL.Spells` | 5 | Alfa_Comodidades, Alfa_Inicio, Alfa_Lya, Alfa_Nucleo, Alfa_Rutas |
| `QoL.Marks` | 4 | Alfa_Bolsas |
| `QoL.Kept` | 3 | Alfa_Bolsas |
| `QoL.Riding` | 3 | Alfa_Enciclopedia, Alfa_Rutas |
| `QoL.Space` | 3 | Alfa_Inicio, Alfa_Lya |
| `QoL.Buttons` | 2 | Alfa_Rutas |
| `QoL.CurrentStep` | 2 | Alfa_Rutas |
| `QoL.GetDeathAdvice` | 2 | Alfa_Lya |
| `QoL.Set` | 2 | Alfa_Bolsas |
| `QoL.Shift` | 2 | Alfa_Comercio |
| `QoL.State` | 2 | Alfa_Lya |
| `QoL.Vendor` | 2 | Alfa_Bolsas, Alfa_Comercio |
| `QoL.XP` | 2 | Alfa_Inicio, Alfa_Rutas |
| `QoL.mapa` | 2 | Alfa_Lya, Alfa_Rutas |
| `QoL.sessionXP` | 2 | Alfa_Inicio |
| `QoL.Death` | 1 | Alfa_Lya |
| `QoL.Equip` | 1 | Alfa_Bolsas |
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

### Ganchos del motor

| Función | Usos | Módulos |
|---|---:|---|
| `Hooks` | 10 | Alfa_Bolsas, Alfa_Comodidades, Alfa_Manada |
| `Hooks.AddLine` | 10 | Alfa_Comercio, Alfa_Comodidades |
| `Hooks.UnitLines` | 10 | Alfa_Comodidades, Alfa_Manada |
| `Hooks.ItemLines` | 9 | Alfa_Bolsas, Alfa_Comercio, Alfa_Comodidades |
| `Hooks.ItemClick` | 2 | Alfa_Bolsas |

### Talentos

| Función | Usos | Módulos |
|---|---:|---|
| `Talents.nodes` | 6 | Alfa_Builds |
| `Talents.Data` | 2 | Alfa_Builds |
| `Talents.edges` | 2 | Alfa_Builds |
| `Talents.specs` | 2 | Alfa_Builds |
| `Talents.tree` | 2 | Alfa_Builds |
| `Talents` | 1 | Alfa_Builds |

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
| `A.Print` | 2 |
| `A.RunCommand` | 2 |
| `A.DragLocked` | 1 |
| `A.LogFullHold` | 1 |
| `A.Puerta` | 1 |

## `motor/`

Archivos de Alfa que viven dentro del motor (se cargan con su `.toc` y usan `ns`, su espacio).

| Archivo | Tipo | Usos de `ns.*` |
|---|---|---:|
| `motor/Alfa/Core/Reemplazos.lua` | nuevo de Alfa | 16 |
| `motor/Alfa/Interfaz/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosGuia.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosVentanas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TitulosGuia.lua` | nuevo de Alfa | 2 |
| `motor/Alfa/Maps/MinimapButton.lua` | reescribe uno de Polestar | 54 |
| `motor/Alfa/Nav/Alerts.lua` | reescribe uno de Polestar | 95 |
| `motor/Alfa/Nav/Arrow.lua` | reescribe uno de Polestar | 240 |
| `motor/Alfa/Quests/PartyChat.lua` | reescribe uno de Polestar | 68 |
| `motor/Alfa/Rares/Toast.lua` | reescribe uno de Polestar | 111 |
| `motor/Alfa/Theme/Theme.lua` | reescribe uno de Polestar | 23 |
| `motor/Alfa/Theme/Widgets.lua` | reescribe uno de Polestar | 346 |
| `motor/Alfa/UI/Dungeons.lua` | reescribe uno de Polestar | 305 |
| `motor/Alfa/UI/GameMenu.lua` | reescribe uno de Polestar | 20 |
| `motor/Alfa/UI/GuideFrame.lua` | reescribe uno de Polestar | 930 |
| `motor/Alfa/UI/Lookup.lua` | reescribe uno de Polestar | 207 |
| `motor/Alfa/UI/Options.lua` | reescribe uno de Polestar | 435 |
| `motor/Alfa/UI/Picker.lua` | reescribe uno de Polestar | 432 |
| `motor/Alfa/UI/StepList.lua` | reescribe uno de Polestar | 81 |
| `motor/Alfa/UI/Welcome.lua` | reescribe uno de Polestar | 81 |
| `motor/Alfa/UI/WhatsNew.lua` | reescribe uno de Polestar | 76 |

Lo que más usan de `ns`:

| Función | Usos |
|---|---:|
| `ns.T` | 133 |
| `ns.Get` | 130 |
| `ns.Widgets.Text` | 129 |
| `ns.Widgets.Color` | 115 |
| `ns.Theme.Media` | 113 |
| `ns.On` | 81 |
| `ns.Theme.Color` | 66 |
| `ns.Widgets.Tex` | 51 |
| `ns.RegisterEvent` | 48 |
| `ns.Set` | 45 |
| `ns.After` | 40 |
| `ns.Theme.Accent` | 37 |
| `ns.Theme.CUT` | 37 |
| `ns.Widgets.Painter` | 36 |
| `ns.Theme.Wash` | 36 |
| `ns.Fire` | 35 |
| `ns.Nav.RGB` | 34 |
| `ns.Anim.To` | 34 |
| `ns.Theme.Metric` | 33 |
| `ns.Widgets.SetButtonText` | 32 |
| `ns.Theme.Hex` | 32 |
| `ns.Theme.Skin` | 31 |
| `ns.Widgets.Button` | 30 |
| `ns.Theme.SkinKey` | 29 |
| `ns.Hidden` | 28 |
| `ns.Guides` | 28 |
| `ns.Guides.Get` | 28 |
| `ns.IsLoggedIn` | 27 |
| `ns.Widgets.ScrollTo` | 25 |
| `ns.Widgets.HideTooltip` | 24 |
| `ns.Compat` | 24 |
| `ns.Widgets.Tooltip` | 23 |
| `ns.Nav` | 22 |
| `ns.Engine` | 22 |
| `ns.Print` | 20 |
| `ns.Widgets.Divider` | 19 |
| `ns.Widgets.ShowMenu` | 19 |
| `ns.Widgets` | 18 |
| `ns.CharState` | 18 |
| `ns.Theme` | 17 |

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
| `Codex.Item` | 17 | `quality`, `sources`, `kind`, `reqLevel`, `reqSkill`, `name`, `reqSkillRank`, `spell`, `status` |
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
| `QuestDB.IsLoaded` | 22 |  |
| `QuestDB` | 15 |  |
| `QuestDB.QuestRecord` | 12 |  |
| `QuestDB.F` | 10 | `FINISH`, `LEVEL`, `MIN`, `START` |
| `QuestDB.IsRunning` | 6 |  |
| `QuestDB.PlayerContext` | 6 | `level` |
| `QuestDB.GetQuestTitle` | 5 |  |
| `QuestDB.IsEligible` | 5 |  |
| `QuestDB.GetQuest` | 4 |  |
| `QuestDB.GreyLevel` | 4 |  |
| `QuestDB.Load` | 4 |  |
| `QuestDB.ObjectivesForItem` | 4 |  |
| `QuestDB.EachSpawn` | 3 |  |
| `QuestDB.CheckAvailable` | 2 |  |
| `QuestDB.Each` | 2 |  |
| `QuestDB.EntityName` | 2 |  |
| `QuestDB.FollowUps` | 2 |  |
| `QuestDB.NameplateIcon` | 2 |  |
| `QuestDB.ObjectivesForNpc` | 2 |  |
| `QuestDB.TimeLimit` | 2 |  |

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

