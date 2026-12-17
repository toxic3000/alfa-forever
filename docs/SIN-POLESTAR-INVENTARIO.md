# Alfa sin Polestar: inventario (fase 1)

Lo arma `python -I tools/sin_polestar.py` (no se edita a mano). Plan: `docs/PLAN-SIN-POLESTAR.md`.
Es un conteo por texto: sirve para ver cuánto falta de una versión a otra, no como lista exacta.

## Resumen

| Qué | Cuántos |
|---|---:|
| Usos del motor desde `src/` (`A.*`, `Alfa.*` y sus alias) | 0 |
| Usos del motor (`ns.*`) desde los archivos propios de `motor/` | 0 |
| Parches a archivos de Polestar (`tools/parches.py`: PARCHES + AGREGADOS) | 0 + 0 |
| Archivos de `motor/` que reescriben uno de Polestar | 0 |
| Archivos de `motor/` nuevos de Alfa (pero cargados dentro del motor) | 53 |
| **Total (lo que `prueba.py` dice como «POLESTAR: N usos»)** | **0** |

## Desde `src/`, por parte del motor

| Parte | Usos |
|---|---:|

## Desde `src/`, por módulo

| Módulo | Usos | Lo que más usa |
|---|---:|---|

## Desde `src/`, por función usada

Agrupado por parte; `Parte` sola = la tabla o el espacio entero (sin función).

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
| `motor/Alfa/Base/Pedazos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Tiempos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Base/Varios.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Core/Reemplazos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosAjustes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosCalidad.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosGuia.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Interfaz/TextosVentanas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Maps/MinimapButton.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Nav/Alerts.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Nav/Arrow.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Quests/PartyChat.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Rares/Toast.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Bienvenida.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Buscador.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/BuscarAjustes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/GameMenu.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/IndiceFilas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Interfaz.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Lanzador.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Mazmorras.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Novedades.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Options.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/UI/Teclas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Aprende.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Atorado.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Buscador.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Comando.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Datos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Fabrica.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/LlegadasPie.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Piso.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Puentes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Puertas.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Ruta.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Seguidor.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Seguir.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Senderos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/SenderosPartes.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Textos.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Velocidad.lua` | nuevo de Alfa | 0 |
| `motor/Alfa/Viaje/Viaje.lua` | nuevo de Alfa | 0 |

Lo que más usan de `ns`:

| Función | Usos |
|---|---:|

## Parches (`tools/parches.py`)

Cada parche cambia un texto de un archivo de Polestar al construir (`tools/build.py`).

| Parte | Parches |
|---|---:|

| Archivo | Parches |
|---|---:|

## Datos (para la fase 2)

Qué piden los módulos a las bases del motor y qué campos leen de lo que devuelven.
Los campos son aproximados: las variables asignadas con esa llamada y sus `.campo` en las 80 líneas siguientes.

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

