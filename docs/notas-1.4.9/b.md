# 1.4.9 — paquete B: Mundo y Recolección con navegación propia

Build: `ALFA_DIST=dist9-b`. Textos: `textos/<loc>/Alfa_1.4.9-b.json` (6 claves nuevas; «tu oficio» y «Te llevo en cuanto termine la pelea.» ya tenían traducción). Prueba nueva: `tools/banco/prueba_149_b_mundo.lua` (13 pasos; falla con HEAD: `tools/falla_antes.py`).

## N.Pines: los pines propios (para todos los paquetes)

`src/Alfa_Mundo/Pines.lua` (va en `Alfa_Mundo.toc` tras `Capas.lua`): **`N.Pines`** = `AlfaMundo.Pines`. Escrito de cero; reemplaza a `Alfa.Pins` del motor para quien lo use. Marcos propios hechos con `N.MarcoBajo`; nunca la reserva de pines del mapa del juego (`AcquirePin`), ningún proveedor de datos, ningún método del mapa que escriba (solo `GetMapID`, `GetCanvas`, `GetCanvasScale`, `GetCanvasZoomPercent`, `GetGlobalPinScale`, `GetGlobalAlpha` y el nivel de marco de sus pines). Los pines del mapa del juego no son botones ni tienen `OnMouseDown/Up`: el clic se lee de `GLOBAL_MOUSE_DOWN/UP` y el derecho pasa al mapa (`SetPassThroughButtons`, fuera de combate).

| N.Pines | Da / hace | Era (Alfa.Pins) |
|---|---|---|
| `Capa(nombre, pines, op)` | pone o cambia una capa. `op = { mundo, minimapa, tipoMinimo, escala }` (también `world`, `minimap`, `minMapType`, `scale`) | `SetLayer` |
| `Limpiar(nombre)` | quita la capa | `ClearLayer` |
| `Visible(nombre, si)`, `EsVisible(nombre)` | ocultar sin borrar; existe y se ve | `SetLayerVisible`, `IsLayerVisible` |
| `Lista(nombre)`, `Version(nombre)`, `Capas()` | los pines; la versión (sube en cada `Capa`); los nombres | `GetLayer` |
| `AlCambiar(fn)` | `fn(nombre)` al cambiar, mostrarse u ocultarse una capa | — |
| `AlPoner(fn)` | `fn(nombre, pines)` antes de guardar (DistanciaPines agrega «A 120 yd, al noreste») | (envolver `SetLayer`) |
| `Mundo(p)` | c, wx, wy de un pin | — |
| `Proyectar(dNorte, dOeste, giro, radio, mitad, rotar, cuadrado, limite)` | x, y (px desde el centro del minimapa), recortado | `Project` |
| `VistaMinimapa()` | radio (yd), giro (nil = norte arriba), cuadrado | `MinimapView` |
| `Vista(mapa, fn)` | la vista compartida de un mapa del juego: `fn(vista, que, t)` con `show/map/size/scale/alpha/hide/tick`; `vista:Level(tipo)`, `vista:PinScale(lejos, cerca)` | `Alfa.MapCanvas.Watch` |
| `Construir(f)`, `Vestir(f, p, tam, lado, nivel)`, `Medalla()` | el aspecto de un pin (medalla y glifo, o ícono), el mismo en los tres mapas | (Pins.lua y Marcas.lua) |

Pin: el mismo formato del motor (`map/x/y/f` o `c/wx/wy`, `icon` «map:glifo» o textura, `size`, `minimapSize`, `color`, `tooltip`, `onClick(boton, dueno)`, `priority`, `text`, `badge`, `ring`, `glow`, `medal`, `state`, `backdrop`, `label`, `etiqueta`, `rumbo`). No hay `edge`, `area`, `hull` ni el rastro (`SetTrail`): ninguna capa de B los usa; quien los necesite, que lo pida.

Costo: la posición en el mundo de cada pin, una vez por versión de su capa; la del mapa a la vista, una vez por mapa. Mapa del juego: se calcula al abrirse, al cambiar de mapa o de capa, y se pinta a lo más 60 marcos nuevos por cuadro (tope 300 pines). Minimapa: un vigía cada 0,5 s **solo si hay capas de minimapa con pines** (`N.Cada("mundo.pines.minimapa")`, se quita solo) y un motor de 30 Hz que se duerme a los 0,4 s quieto; tope 120 pines; en combate no toman el ratón. Con Alfa oculto (`ALFA_HIDDEN`) todo se esconde.

El mapa de Alfa (`Marcas.lua`, `Mc.CapaDe`) lee primero `N.Pines` y, si no hay capa con ese nombre, `Alfa.Pins` (las del motor y las de los módulos que aún no migran). `DistanciaPines.lua` sigue envolviendo `Alfa.Pins.SetLayer` (para esas capas) y además `N.Pines.AlPoner`.

**Para los demás paquetes:** cambiar `A.Pins.SetLayer(n, p, { world, minimap })` → `N.Pines.Capa(n, p, { mundo, minimapa })` (las claves en inglés también valen), `ClearLayer` → `Limpiar`, `SetLayerVisible` → `Visible`, `GetLayer` → `Lista`, `IsLayerVisible` → `EsVisible`, `A.MapCanvas.Watch(WorldMapFrame, fn)` → `N.Pines.Vista(WorldMapFrame, fn)`. Alfa_Mundo carga antes que los módulos que la tengan en `OptionalDeps`; si no, leer `N.Pines` al usarlo (no al cargar). **E** (flecha): `Arrow.lua` podría dibujar sus pines (`nav.*`) aquí cuando deje los del motor.

## Migración

`python -I tools/migrar.py Alfa_Mundo Alfa_Recoleccion`: 40 cambios automáticos (`Nav.SetTarget/GetTarget/ReleaseTarget/StartTrip/BackToGuide/GetTargetWorld/GetTaxiNode/UnknownTaxiOn` → `N.Viaje.*`, `FormatDistance` → `N.Viaje.Distancia`). A mano: los 11 «NO SE PUDO» y todo Pins/Maps/MapCanvas.

| Módulo | Antes (HEAD) | Después | Navegación | Mapas | Raros |
|---|---:|---:|---|---|---|
| Alfa_Mundo | 239 | 106 | 143 → 46 | 39 → 6 | 0 → 0 |
| Alfa_Recoleccion | 54 | 16 | 43 → 11 | 3 → 0 | 0 → 0 |

Núcleo del motor también baja (Mundo 21 → 18, Recolección 3 → 0: `MapCanvas` → `N.Pines.Vista`). Datos igual (Mundo 30; Peligros reusa su única llamada al Codex para el nombre). `sin_polestar.py --contar`: 5286 → 4586 en total con todos los paquetes, nada sube.

A mano, con forma (no solo nombre):
- Todas las capas de Mundo (`Descubrir`, `Entradas`, `MisionesColor`, `Peligros`, `Servicios`, `Marcadores`) y de Recolección (`MapaMundo`) en `N.Pines`; `Mapa.lua` (Recolección) y `MapaJuego.lua` (Mundo) sobre `N.Pines.Vista`; `Minimapa.lua` (Recolección) con `N.Pines.VistaMinimapa/Proyectar` (sin Alfa_Mundo, sin puntos en el minimapa: antes dependía del motor).
- `Maps.LevelColor/FormatLevels` → `Geo.ColorNiveles/TextoNiveles`; `Maps.Faction/Allowed` → `Geo.Faccion/Permitido`; `Maps.FormatCoords` → `Mk.TextoCoords` propio (igual: décima redondeada, «—»); `Maps.FormatTime` → `N.Duracion`; `Maps.UnexploredOverlays` → `Ds.NoExploradas` (Descubrir); `Maps.Client.TaxiSlot/TaxiCurrent` + `TaxiNodeByName` → `Tr.Ranura` (C_TaxiMap del juego: el id del nodo viene con la ranura).
- Nombres del juego, no del motor: maestro de vuelo con `N.Viaje.Nodo(id).nombre` (`Ds.NombreVuelo`, VueloCerca corto), destino de un portal con `N.Cliente.NombreArea`, oficio con `N.Cliente.NombreOficio` (sin nombre: «tu oficio», antes salía el número).
- `Nav.MEDIA` → la ruta de siempre; Recolección/Ruta.lua `SetTarget/GetTarget/ReleaseTarget` → `N.Viaje.Destino/DestinoActual/Soltar`.

### Lo que queda (sin pareja propia; no se inventó)
- `Trayecto.lua`: `RouteLines.GetPaths/Style/DOT_COLORS` y `RouteStrokes.*` (la línea de la ruta en el mapa de Alfa: tiene que ser la misma que dibuja la flecha del motor mientras E no use `N.Viaje.Ruta()`), `A.FlightTracks`, `Maps.GetFlight` (tiempo que queda de vuelo: `N.Viaje` mide vuelos pero no publica el que va en curso) y `Nav.travel.Progress/Remaining` (lo que falta del viaje, el mismo número que la flecha). Cuando E pase la flecha a `N.Viaje.Ruta()`, la ficha y la línea pueden salir de `N.Viaje.Tramos()` y `N.Viaje.Camino()`.
- `Entradas.lua`: la lista de portales a pie (`Nav.GetTravelData().portals`): `N.Viaje` tiene `portales` en su red pero no los publica. Pedido al coordinador: `N.Viaje.Portales()` (o `Nodo`-like por tipo).
- `Horarios.lua`: escribe `A.Nav.HorarioDeLaManada` para `motor/Alfa/Nav/Arrow.lua` (E). Ahora también `AlfaMundo.HorarioDeLaManada`: E puede leerlo de ahí y entonces se borra la línea del motor.
- Recolección: `Nav.OtroLugar` (Ruta.lua: el clic en la flecha pasa a la siguiente parada; lo lee Arrow.lua, E) y `Nav.nearby.Go("bank"/"trainer")` (Avisos.lua, Recoleccion.lua: «Llévame al banco», el instructor más cercano; no hay buscador de servicios propio).
- `Marcas.lua`/`DistanciaPines.lua` leen y envuelven `Alfa.Pins` para las capas del motor y de otros módulos (se van solas cuando ya nadie publique ahí).
- `A.UI.ZoneArt` (Descubrir, Lienzo: las piezas del mapa por descubrir) e `A.Debug` siguen (interfaz/núcleo).

## Niveles de zona desde AlfaDatos (fuera pfQuest en la 1.5.0)

`src/Alfa_Mundo/Niveles.lua` (`M.Niveles`, `AlfaMundo.NivelesZona(zona)`, `/alfa niveles [todas]`, callado). De AlfaDatos: criaturas de rango 0 **sin banderas** (sin misiones, comercio ni guardias que charlan: así salen los guardias de 55 de las ciudades), contadas por punto, del 10 % al 90 % sin las que están más de 15 niveles bajo la mediana (los bichitos), con al menos 8 puntos. La zona de cada punto la dice el juego (`AlfaDatos.EnMapa`), y una cueva cuenta para su zona (`Nv.ZonaDe`: sube por `parentMapID` hasta un mapa de tipo 3). Se calcula **una vez por cuenta** (firma: versión + esquema + nº de PNJ de AlfaDatos), en lotes de 3 ms por cuadro, nunca en combate, y solo con AlfaDatos ya cargado (lo carga el mapa de Alfa al abrirse, `Mc.PrepararDatos`, o quien lo pida; `ADDON_LOADED` de Alfa_Datos lo dispara a los 5 s). Queda en `AlfaNucleoDB.mundo.nivelesZona` (unas 40 zonas). Mientras no esté: la tabla del motor (pfQuest, respaldo hasta la 1.5.0: es lo único que queda de Mapas en `Niveles.lua`) y luego `C_Map.GetMapLevels`. `Geo.Niveles` (mapa de Alfa, salidas, buscador) y `Llevar.lua` (Recolección) lo usan.

**Comparación** (fuera del juego, aproximando la zona de cada punto con el rectángulo de zona más chico que lo contiene; en el juego la da C_Map y es exacta): 40 de 43 zonas con rango (las 3 de Forever, Hyjal/Zephras/Riverglades, no están en las bases: siguen con pfQuest hasta aprenderlas); 22 dentro de ±3 en los dos extremos; diferencia media 4,2 en el mínimo y 3,5 en el máximo. Iguales o casi: Tirisfal 1-9 (1-10), Dun Morogh 1-9 (2-10), Teldrassil 1-10, Badlands 36-42 (36-43), Plaguelands 52-58/54-59, Hillsbrad 20-33 (21-33), Hinterlands 42-50, Redridge 16-26, STV 33-44, Wetlands 20-28, Darkshore 10-21, Stonetalon 15-25, Desolace 31-38, Feralas 41-49, Tanaris 42-50, Azshara 47-55, Silithus 53-59, Winterspring 55-59. Lejos por la aproximación de rectángulos (zonas que se enciman): Westfall 10-35 (le cae Duskwood), Felwood 11-54 (Darkshore), Durotar 3-19 y Barrens 3-18 (se pisan), Deadwind 25-59, Alterac 19-55, Dustwallow 21-40. **Revisar en el juego con `/alfa niveles todas`** (dice cada zona con «antes»): si alguna zona real sale rara, se ajusta el filtro (BICHITOS, MINIMO) antes de quitar pfQuest en la 1.5.0.

## Raros desde AlfaDatos

`Peligros.lua`: con AlfaDatos cargado, los élites y raros salen de `AlfaDatos.Info` (rango 1 élite, 2 raro élite, 4 raro; el 3, jefe, no; con banderas, no), con sus puntos en el mapa de su zona (`Niveles.ZonaDe` + `N.Cliente.MundoAMapa`; lo de mazmorras no cae en ninguna zona). El nombre: `AlfaDatos.Nombre` (lo aprendido) y, si el Codex ya está cargado, el suyo (nunca se carga por eso); si no, «Raro élite, nivel 24». Sin AlfaDatos, el Codex como antes (respaldo). Al cargarse AlfaDatos, un índice armado con el Codex se rehace (`Pe.DeAlfa`). El mapa de Alfa ya no carga el Codex por los peligros si hay AlfaDatos.

## Navegación de Mundo/Recolección a N.Viaje

Todo destino, viaje y vuelta a la guía de Mundo (Marcadores, Ir, Servicios, Descubrir) y de Recolección (Ruta.lua) va por `N.Viaje` (`Destino`, `DestinoActual`, `Soltar`, `Empezar`, `VolverALaGuia`, `MundoDestino`, `Nodo`, `NodosPorAprender`, `Distancia`).

## Mejoras

- **C55** (Llevar.lua `Ll.Ritmo(tipo)`): con tipo, también los objetos por nodo de ese tipo (`Ll.ObjetosDelTipo`): en una sesión de un solo tipo cuenta todo lo juntado (las gemas de una veta incluidas); en una mezclada, lo que sale de nodos de ese tipo (`AlfaRecoleccion.TipoDe`). Antes «hierbas» daba los objetos por nodo de todo junto (con 20 vetas de 3 menas y 20 hierbas: 2 en vez de 1).
- **O59** (Rastro.lua): yardas enteras (`floor(x + 0.5)`, antes una décima) y `Ra.Ralear` quita uno de cada dos de la primera mitad moviendo cada punto una vez (antes 450 `table.remove` por cada una de las tres listas de 1800 puntos: más de un millón de movidas); el resultado es idéntico (la prueba lo compara con el algoritmo viejo).
- **C50** (lo mío: Llevar.lua y Ruta.lua): `Ll.Velocidad(estado)` lee `N.Viaje.Velocidad` (Velocidad.lua del coordinador: la del juego o la aprendida de tu estado; un secreto cuenta como «no sé» y vuelve a la de fábrica). «Llévame»: «unos N min a pie» a tu velocidad y con el rodeo de `N.Viaje` (x1,25); montado, «unos N min montado» con tu montura. El resumen y el rendimiento de una ruta de Recolección también.
- **U26** (Recolección): «Subir mi oficio», «Vuelta de mi nivel» y `/alfa recoleccion llevame` en combate decían nada (o «No encontré ese recurso»): ahora «Te llevo en cuanto termine la pelea.» y lo hacen al terminar (`N.FueraDeCombate`). Mundo ya lo hacía (Ir.lua).
- **U31/U75**: `revisar.py` no avisa nada de mis carpetas (ni texto técnico ni avisos sin botón). Los textos nuevos de `/alfa niveles` nombran el comando a propósito (responden a un comando).

## Pruebas

- `prueba_149_b_mundo.lua` (nueva, 13 pasos): N.Pines (capas, AlPoner/DistanciaPines, geometría del minimapa con giro y bordes, minimapa con marcos propios, mapa del juego simulado: el pin donde va, no es botón, el clic por GLOBAL_MOUSE, nada escrito en el mapa ni pedido a su reserva), Mundo/Recolección fuera de `Alfa.Pins`, niveles (cálculo, AlfaDatos falso, combate, `Geo.Niveles`, `AlfaMundo.NivelesZona`), Peligros con rangos, C50, C55, U26, O59, vuelos (ranura y nombre del juego, rincones por descubrir). **Falla con HEAD** (`falla_antes.py`: 8 pasos).
- Viejas tocadas («puente 1.4.9»: las capas se leen de `N.Pines`, los viajes de `N.Viaje`): `prueba_118`, `prueba_121` (taxi del juego y `AlfaViaje.Nodo`), `prueba_128_interfaz`, `prueba_129_lya` (`AlfaViaje.NodosPorAprender`), `prueba_130_lya` y `prueba_131_rutas` (Peligros con el Codex de prueba: AlfaDatos apagado), `prueba_138_mundo`.
- En verde con `dist9-b`: build, revisar (0 errores, nada mío), humo (0/0), las 45 escenas de Mundo/Recolección/mapas (incluidas `prueba_140_dia`, `prueba_botones`, `prueba_141_raton`, `prueba_letras`, `prueba_149_viaje*`), `globales.py` (0), `fabrica.py` (0 cambiadas; las 2 nuevas no son mías), `textos.py estado` (nada mío falta).
- `tools/prueba.py` completo con `dist9-b` (el árbol con los otros paquetes a medias): «con problemas», nada de Mundo ni Recolección: Respaldos (`prueba_129_nucleo`, `1.4.4 nucman`), Bolsas/Equipo (1.3.0, 1.4.0, 1.4.8), Manada 1.3.2, Combate (resumen solo), anuncios de zona peligrosa (`Alfa_Nucleo/Zonas.lua`, 1.3.7/1.4.0), escalas del vuelo (`Alfa_Comodidades/Vuelo.lua`), `D.Lejania` (Mazmorras). `docs/MAPA.md` atrasado (`Pines.lua` y `Niveles.lua` son nuevos): `python -I tools/mapa.py` al juntar. POLESTAR sin subir.

## Revisar en el juego

- Mapa del juego (M): salidas de zona, portales, por descubrir, vuelos que faltan, peligros, misiones por color, entrenadores/provisiones y tus marcadores se ven igual que antes (tamaño con el zoom, cuadro, clic izquierdo; el derecho sigue siendo del mapa). Abrir y cerrar el mapa **con la interfaz de mando**: nada de «acción bloqueada».
- Minimapa: marcadores y salidas/portales cercanos; con el minimapa que gira y con uno cuadrado; en combate no atrapan clics.
- `/alfa niveles todas` tras abrir el mapa de Alfa (calcula unos segundos): comparar con «antes»; los nombres y niveles de zona del mapa de Alfa cambian a los propios.
- Peligros con AlfaDatos: los guardias de las ciudades no salen; los raros sí (y su nombre, si ya lo viste).
- Recolección: «Llévame» montado dice «montado» y el tiempo de tu montura; «Subir» en combate espera a que termine la pelea.
