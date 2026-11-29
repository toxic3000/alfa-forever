# 1.5.0, oleada 3, B4: el mapa del juego y el minimapa sin el motor

Build: `ALFA_DIST=dist15-o3b4`. Textos: `textos/<loc>/Alfa_1.5.0-o3b4.json` (18 por idioma; los que ya estaban
traducidos en otro archivo del mismo idioma se quedan con esa traducción) y el inglés en `src/Alfa_Mundo/Textos.lua`
(bloque «1.5.0 (oleada 3, B4)»). Prueba nueva: `tools/banco/prueba_150_o3b_mapa.lua` (10 pasos; **falla con HEAD**,
`tools/falla_antes.py`).

## Regla de convivencia

Cada pieza nueva pregunta `AlfaBase.MotorTiene(parte)` (nuevo en `motor/Alfa/Base/Puente.lua`): mientras el motor tenga
su parte («Nav», «Maps», «RouteLines»), la pieza de Alfa calla en el mapa del juego (nada sale dos veces). Sin el motor
(o sin el puente: `MotorTiene` nil), corre entera. Las capas de N.Pines se publican siempre (el mapa de Alfa las lee por
nombre, `Marcas.lua`), pero sin superficie del juego mientras el motor esté.

## Lo reescrito (de cero; del motor solo se leyó qué hace)

| Antes (motor) | Ahora (Alfa) | Ajustes (los de siempre) |
|---|---|---|
| `Nav.lua`, `Maps.lua`, `RouteLines.lua`, `RouteSparkle.lua`, `Pins.lua`, `Journey.lua`, `Nearby.lua`, `Prompts.lua`, `Travel.lua`, `Transit.lua`, `Walk.lua`, `Upcoming.lua`: los valores de fábrica | `motor/Alfa/Viaje/Fabrica.lua` (en `Viaje.xml`, carga antes que el motor; mismos valores, solo lo que nadie registró) | `nav.*` (flecha, pines, línea, clic, botón, ruta) y `maps.*` (incluidos `minimapButton`/`minimapButtonAngle`: el botón del minimapa sigue sin el motor) |
| `Nav/Layers.lua` (nav.target, nav.route, nav.spots) | `src/Alfa_Mundo/Destino.lua` | `nav.worldPins`, `nav.minimapPins` |
| `Maps/RouteLines.lua` + `RouteStrokes.lua` + `RouteSparkle.lua` | `src/Alfa_Mundo/LineaJuego.lua` (la geometría de `Trayecto.Caminos`) | `nav.routeLines`, `lineStyle`, `lineWidth`, `dotColor`, `minimapRoute`, `minimapRouteAlpha`, `minimapRouteSize`, `minimapLineSize`, `minimapDotsSize` |
| `Maps/TravelPins.lua` | `src/Alfa_Mundo/PinesViaje.lua` (`N.Viaje.LugaresDeViaje`, nuevo en `Viaje/Seguir.lua`) | `maps.taxiPins`, `dockPins`, `innPins`, `travelMinimap` |
| `Maps/WorldMap.lua`, `Maps/Reveal.lua`, `Maps/Coords.lua` | `src/Alfa_Mundo/InfoMapa.lua` (`AlfaMapInfo`, `AlfaMinimapCoords`, mismos nombres) | `maps.zoneLevels`, `coords`, `reveal`, `minimapCoords` |
| `Nav/Journey.lua` (Mayús/Alt+clic) y `Nav/Nearby.lua` (menú de rastreo) | `src/Alfa_Mundo/ClicMapa.lua` («Buscar cerca» abre lo de `AlfaCerca`) | `nav.mapPlan`, `nav.nearbyMenu` |
| `Nav/Prompts.lua` (`AlfaTravelButton`) | `src/Alfa_Mundo/BotonViaje.lua` (mismo nombre: su tecla sirve) | `nav.castPrompt` |

Otros cambios: `N.Pines` entiende `borde = true` (o `edge`) en una capa: en el minimapa lo lejano se pega a la orilla
(antes los pines lejanos simplemente no salían; solo la usa `nav.target`).

## Lo que cambia para el jugador (sin el motor)

- **Destino**: igual (glifo de meta, color de la flecha, brillo, en la orilla del minimapa). Lo que se pierde: el disco
  suave de un destino «de área» que no es de una meta de la guía (`target.area`), y las capas `nav.goals`/`nav.areas`/
  `nav.goalAreas`/`nav.here*` del motor (dependen de la guía del motor; con AlfaGuia ya salían vacías).
- **Línea de la ruta**: el estilo «destellos» (sparkle, animado) se dibuja como línea, igual que en el mapa de Alfa
  desde la 1.5.0 (los `sparkle*` se siguen guardando). Lo caminado no se atenúa: la línea es la de lo que falta según
  N.Viaje (el tramo de ahora entero). El rastro de puntos sin línea (`nav.trailDots`, solo con `routeLines` apagado) no se rehízo.
- **Vuelos**: la lista de destinos del cuadro sale de la red de Alfa (vuelos directos); los nombres, de lo que Alfa
  aprendió del juego, y si no, la zona. Clic en un maestro de vuelo: la flecha te lleva (antes no hacía nada).
- **Barra del mapa**: «Tú» en vez de «Jugador»; mismos números. Las etiquetas de nivel del continente salen en el centro
  del rectángulo de cada zona (antes, en un punto propio de la tabla vieja del motor).
- **Zonas sin descubrir**: solo las piezas que algún personaje de tu cuenta ya descubrió (`Exploracion.lua`). Lo que
  nadie de tu cuenta ha pisado sigue tapado: la tabla completa del motor (`UI/ZoneArtOverlays.lua`) salió de wago.tools
  (datos de un sitio web), no se puede copiar.
- **Botón de viaje**: solo para hechizos de viaje de clase; la piedra de hogar ya la da el botón de Comodidades.
  Lo que se pierde: el clic derecho «Saltar este tramo» del botón (`/alfa skipleg`), que era del planificador del motor.
- **Fuera**: el sustituto de TomTom (`nav.answerTomTom`, apagado de fábrica), `/way` (Alfa tiene `/alfa way`), seguir la
  flecha de TomTom (`nav.followTomTom`, apagado) y el puente a TomTom (`nav.tomtom`: poner el punto de TomTom si está
  instalado). Ninguno estaba en las páginas de Alfa salvo `nav.tomtom`.

## Para D (lo que puede quitar del armado)

Muertas para el jugador o ya reemplazadas (con esto): `Nav/Layers.lua`, `Upcoming.lua`, `Baked.lua`, `Handoff.lua`
(solo con Shortest Path Forever), `Danger.lua`, `Travel.lua`, `Walk.lua`, `Follow.lua`, `Transit.lua`, `TravelData.lua`
(el planificador viejo: N.Viaje lo reemplaza; el motor lo seguía corriendo de fondo por `WAYPOINT_CHANGED`), `Journey.lua`,
`Nearby.lua`, `Prompts.lua`, `Bridges.lua` (TomTom), `Pins.lua`, `MapCanvas.lua`, `Regions.lua`; `Maps/Maps.lua`,
`WorldMap.lua`, `ZoneLevels.lua`, `Reveal.lua`, `Coords.lua`, `TravelPins.lua`, `FlightPaths.lua`, `RouteStrokes.lua`,
`RouteSparkle.lua`, `RouteLines.lua`, `Dungeons.lua` y `Service*.lua` (Alfa_Mazmorras/Capa y Alfa_Mundo/Servicios),
`Instances.lua` (el registro de entradas: Alfa_Mazmorras/Cronometro cuenta el límite por hora; `/alfa instances` y la
ventanita `instanceDisplay`, apagada de fábrica, se van). `Maps/FlightTimer.lua` es de otro agente B (temporizador de vuelo).
`UI/ZoneArt*.lua` (datos de wago.tools) no debe viajar.

## Para los demás

- **C (Alfa_Rutas)**: `Barcos.lua`, `CerrarTodo.lua`, `Entrega.lua`, `MapaGrupo.lua`, `RutaGrupo.lua` publican en
  `Alfa.Pins` (el renderizador del motor): pasarlos a `N.Pines.Capa/Limpiar` (misma forma de pin). `Cerca.lua` (AlfaCerca)
  todavía busca con `Alfa.Nav.nearby` del motor: sin él, «Buscar cerca» (también la del menú de rastreo) no encuentra nada.
- **A (Options.lua)**: las filas de `nav.mapPlan`, `nav.nearbyMenu` y `nav.castPrompt` vivían en las páginas del motor
  («Guía > Flecha y rutas», «Calidad de vida > Viaje»); si se quieren en Alfa, son tres interruptores con esas rutas.
  Las capas (`Capas.lua`) ya traen las de pines, línea, vuelos, niveles, coordenadas y zonas sin descubrir.
- **D**: `motor/Alfa/Viaje/Fabrica.lua` es nuevo (en `Viaje.xml`; `build.py` avisa que no está en `motor/BASE.json`).
  Texturas: los glifos `Media/Map/icon-*.tga` y `Media/Nav` que usan los pines vienen del motor (ya anotado en mundo.md §6.4).

## Pruebas (con `ALFA_DIST=dist15-o3b4`)

- `prueba_150_o3b_mapa.lua`: 10 pasos, mis pasos sin errores (los 2 errores del banco de hoy son de otros:
  `Quests/Party.lua:2225` y `UI/RouteChoice.lua:492`). Falla con HEAD. La línea del minimapa: ~0,6–1,7 ms por dibujo de
  400 puntos en el banco según la carga de la máquina (tope 4 en el banco; el juego es mucho más rápido), 15 por segundo
  como mucho y solo al moverte.
- `prueba_150_flecha` (13 pasos), `prueba_150_mundo`, `prueba_149_b_mundo`, `prueba_150_recoleccion`: solo los dos
  errores de otros. `prueba_149_flecha`: falla en los colores de la flecha («arrow», «text»...: el tema; Theme.lua lo está
  quitando A), no por esto. `prueba_141_raton`: `AlfaModal` de `Theme/Widgets.lua` (de A).
- `revisar.py` 0, `humo.py` 0/0, `globales.py` 0, `textos.py estado` sin faltantes nuevos, `colisiones` sin las mías.
- No hay pruebas viejas que simularan estas piezas del motor (solo `prueba_116` usa `Maps.GetFlightFrame`, del
  temporizador de vuelo, de otro agente).

## Revisar en el juego (sin el motor)

1. Con un destino lejos: el pin en la orilla del minimapa, girando con él; en el mapa del juego, con brillo.
2. Un viaje con vuelo: las paradas en el mapa del juego, la línea (y su color por tramo) en el mapa y en el minimapa,
   recortada a la orilla redonda (y cuadrada con un minimapa cuadrado).
3. Mapa del juego: vuelos verdes/ámbar con «?», muelles con su cuadro, la barra de abajo con coordenadas y niveles,
   las etiquetas de nivel en un continente; con un personaje nuevo, las piezas que exploró otro personaje, en tono frío.
4. Mayús+clic en el mapa y en el minimapa, Alt+clic sobre un ícono, y otra vez para soltar. Con el chat abierto,
   Mayús+clic pone el enlace (no la flecha).
5. Un mago con una ruta que usa Teletransporte: el botón bajo la flecha, en combate no cambia hasta salir.
6. La lupa del mapa y el menú del minimapa: «Buscar cerca».
