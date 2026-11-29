# 1.4.9 — paquete E: la flecha sobre N.Viaje

Build: `ALFA_DIST=dist9-e`. Textos: `textos/<loc>/Alfa_1.4.9-e.json` (10 por idioma; los demás ya tenían traducción). Pruebas nuevas: `tools/banco/prueba_149_flecha.lua` (9 pasos) y `tools/banco/prueba_149_eta.lua` (8 pasos). Perfil: `python -I tools/perfil.py --flecha` (`tools/banco/perfil_flecha.lua`).

## Qué cambió

**La flecha sigue la ruta de Alfa.** `motor/Alfa/Viaje/Seguir.lua` (nuevo) sigue `N.Viaje.Ruta()` tramo por tramo con las mismas reglas y distancias que usaba el motor (Travel.Aim: fin de caminata a 12 yd, a 40 si ahí sale un barco/zepelín/tranvía; a bordo a 60; llegada del transporte, del portal o de la piedra a 120; 90 yd lejos del maestro de vuelo o del muelle sin subir = otro plan; tras aterrizar o una pantalla de carga, otro plan; caminando, cada 3 s se pregunta de nuevo (guardado: casi gratis) y tras 30 s y 50 yd se toma solo si va por OTRO camino). Cada tramo lleva los campos del motor (`kind, from, to, label, seconds, rest, transport, side, place, saved, stops`) con sus nombres y la instrucción con las mismas palabras de antes («Camina hasta el maestro de vuelo», «Vuela a %s», «Toma el barco a %s», «Piedra de hogar a %s: ahorra 9 min»…), así la placa de llegada, la placa de la piedra, la tarjeta del viaje y el aviso de barcos se ven igual.

**Del motor queda solo lo que Alfa todavía no sabe** (todo por `motor/Alfa/Base/Puente.lua`, por nombre, y todo se apaga si `B.NavDelMotor()` da nil):
1. **La caminata, si el motor camina AL MISMO lugar** (el mismo maestro de vuelo, muelle, portal o el destino, a 60 yd: `B.MotorCaminaA`): la guía él, con sus caminos medidos, **los elevadores** (Entrañas, Cima del Trueno, el Gran Elevador), puertas, puentes, túneles y sus letreros, y los **pueblos enemigos** (`TakeWarning`). Se decide una vez por tramo y por versión de la ruta del motor. En los 30 viajes, ~la mitad de las muestras caminando son de este tipo (marcadas `*` en la prueba).
2. **El último tramo** (o una ruta que es solo caminar y el motor no va por el mismo lado): `B.MuestraDirecta()` = `Nav.Sample` del motor derecho al destino (su ruta apagada solo durante esa llamada): la llegada (sonido, `NAV_ARRIVED` una vez), el piso arriba/abajo y su camino medido.
3. **Horarios** de barcos, zepelines, tranvía y elevadores: `Nav/Transit.lua` (sus avistamientos) por `V.Horarios()`; el transporte propio se empareja con el del motor por sus muelles (`B.TransporteDelMotor`). Si el motor no tiene hora, lo que Alfa midió en el muelle (`P.Espera`); si nada, medio período.
4. **Nombres** que el juego todavía no le dio a Alfa: maestro de vuelo (`Travel.TaxiName`), extremos de barco y portal (`Travel.PlaceName`). Antes se prueba lo propio (nombre del juego del maestro de vuelo, nombre del muelle aprendido con `GetSubZoneText` parado ahí, nuevo en `Aprende.lua`) y, sin motor, la zona del punto (`C_Map.GetMapInfoAtPosition` en el mapa del continente).
5. **Sin respuesta de Alfa** (paquete sin cargar, en combate al cambiar de destino, sin posición): la flecha del motor como antes; vuelve a intentar cada 3 s.
6. **El botón seguro de la piedra** (QoL/Buttons.lua): el puente envuelve `Buttons.WantsHearth` para que salga también con el tramo de piedra de Alfa (y lo despierta con `FLIGHT_MARK_CHANGED`, que solo escucha Buttons).
7. Lo que no es navegación y sigue en `Nav`: `SetHudFont` (7) y `Wash` (2) (letra y lavado del tema: se van con el Theme en la 1.5.0), `HandedOff`/`HiddenWithGuide`/`TomTomArrowGuides`/`HandoffOption` (pasarle la flecha a Shortest Path Forever o TomTom), `RegisterModule`/`Nav.arrow` (los avisos OnTarget/Refresh/OnSettings/OnTheme y el repaso de cada segundo; sin motor la flecha oye `WAYPOINT_CHANGED`), y las ranuras que escriben otros módulos (`Nav.OtroLugar`, `Nav.HorarioDeLaManada`, `Nav.VentanasDeAlfa`, `Nav.ResetArrowPosition`): se leen las dos, la propia primero.

**Colores:** `Arrow.RGB` (Kit `K.Color`, mismos tokens del tema) en lugar de `Nav.RGB`; nombres que la paleta del motor no tenía («npc», «textMuted») salen como «text», como antes (la prueba compara los 10 con `Nav.RGB`).

**Sin motor** (la 1.5.0; en el banco `AlfaBase.NavDelMotor = nil`): N.Viaje lo hace todo: destino, ruta, caminata por la red a pie de Alfa (`V.Camino`, un camino por tramo, «lo que queda» precalculado, otro camino si te sales 160 yd, a lo más uno cada 2 s, nunca en combate), llegada con su sonido y `NAV_ARRIVED`, nombres del juego. La prueba recorre 10 viajes así.

## API nueva (`N.Viaje`, firmas en el encabezado de `Seguir.lua` y `Velocidad.lua`)

- `V.Muestra()` (= `Nav.Sample`), `V.EstadoOculto(s)`, `V.Piso()`, `V.Fuente()` ("propio" | "motor"), `V.Seguimiento()` (el viaje que sigue la flecha, con los nombres de `Nav.travel`: `Active, CurrentLeg, NextLeg, CurrentLabel, Remaining, TakeWarning, PlaceName, version`).
- `V.Tramos()` → tramos, actual, fuente (los de Alfa; los del motor solo mientras él guía esa caminata). Movido de `Viaje.lua` a `Seguir.lua`.
- `V.Horarios()` → `{ Now, NextDeparture, NextArrival, Riding, Caption }` (lo de `Nav/Transit.lua`).
- `V.NombreLugar(p)`, `V.Trazos()` → `{ { kind, puntos = { c, x, y, x, y… }, actual }, … }` (vuelos por sus escalas, caminatas por la red a pie), `V.Portales()` (pedido de B), `V.TiempoVuelo(a, b)`.
- Ranuras: `V.OtroLugar = { disponible, ir }`, `V.HorarioDeLaManada(id)` (también lee `AlfaMundo.HorarioDeLaManada`), `V.VentanasDeAlfa` (la misma tabla que `Nav.VentanasDeAlfa`), `V.Flecha()` (= `Nav.arrow`), `V.RestablecerFlecha()` (= `Nav.ResetArrowPosition`).
- Mensaje `ALFA_VIAJE_RUTA` (tramos, actual) al planear o pasar de tramo (la flecha lo oye como `ROUTE_CHANGED`).
- `AlfaCharDB.alfaViaje.sigue` (el viaje en curso, para el /reload), `.velocidad` (C50); `AlfaDB.alfaViaje.nombres[idioma]` (nombres de muelles).

Para el coordinador (tabla `VIAJE` de `tools/migrar.py`, no la toqué): `ResetArrowPosition → RestablecerFlecha`, `OtroLugar → OtroLugar`, `HorarioDeLaManada → HorarioDeLaManada`, `VentanasDeAlfa → VentanasDeAlfa`, `Sample → Muestra`, `IsHiddenState → EstadoOculto`, `FloorHint → Piso`; `Nav.arrow → V.Flecha()` a mano.

**Para B (Trayecto.lua, la línea de la ruta):** cambiar `RouteLines.GetPaths`/`Nav.travel` por `V.Tramos()` (los tramos que sigue la flecha, con `from/to/stops`) o directo `V.Trazos()` (los puntos en yardas del mundo, por tramo, `actual` marcado) y pasarlos por `RouteStrokes.Path` como hoy. `V.Fuente() == "motor"` = esa caminata la guía el motor (sus caminos están en su `RouteLines`). Recolección puede seguir escribiendo `Nav.OtroLugar` o pasar a `N.Viaje.OtroLugar` (la flecha lee las dos).

## Mejoras

- **C50** — una sola velocidad: `motor/Alfa/Viaje/Velocidad.lua`: `V.Velocidad([estado])`, `V.VelocidadAhora()`, `V.EstadoMovimiento()` ("pie", "montado", "nadando", "forma", "vuelo"), `V.Moviendote()`, `V.VELOCIDADES`. `GetUnitSpeed` por `N.LeerNumero`; la de carrera de cada estado se aprende (montura épica incluida, forma de viaje, nadar) a lo más una vez por segundo y en las muestras de `Aprende.lua`. En secreto (combate, mazmorra) sale lo aprendido para tu estado. La usan `V.Ruta` (antes leía `GetUnitSpeed` suelto), `Arrow.Velocidad` (la tarjeta) y el «≈ … montado/a pie» de la flecha (antes 11,2 fijo: ahora tu montura).
- **C53** — vuelos medidos de punta a punta: en `Ruta.lua` un vuelo con escalas (A→B→C) dura lo medido de A a C si alguien lo midió (antes la suma de las escalas estimadas); `t.medido`. `V.TiempoVuelo(a, b)` para los demás (lo medido manda).
- **C70** — `prueba_149_eta.lua`: el tiempo de la flecha parado a pie, montado (aprendido 14 yd/s), IsMounted y GetUnitSpeed en secreto, caminando (velocidad de cierre), un salto de 600 yd (C49: cierre a cero, vuelve el estimado) y los estados nadando / forma.

## Pruebas

- `prueba_149_flecha.lua` (la flecha DE VERDAD, su OnUpdate): los 30 viajes de `prueba_149_viaje.lua` de punta a punta (camina hacia donde apunta, vuela, sube al barco, cruza el portal): **30 de 30 llegan con la placa**, los tramos esperados salen, cada vuelo/barco/zepelín/tranvía/portal enseña su tarjeta y lo decide Alfa; el aterrizaje replanea desde donde bajas; **/reload a bordo del zepelín** sigue en el mismo tramo y a bordo; **combate** al cambiar de destino (del motor mientras tanto, de Alfa al salir); **piedra de hogar** (su placa y el tramo siguiente); **sin motor** 10 viajes; colores iguales a `Nav.RGB`; `V.Portales/TiempoVuelo`.
- Fallan con el código de antes (build `dist9-e-antes` = este build con Arrow/Alerts de HEAD y Viaje/Puente del coordinador): las dos, 8 y 1 fallas.
- Verdes con `dist9-e`: `prueba_149_viaje`, `prueba_149_viaje_borde`, `prueba_139_flecha`, `prueba_140_mundo`, `prueba_140_dia`, `prueba_141_viaje`, `prueba_138_avisos` y las 44 escenas que tocan la flecha/avisos/Transit. Las que fallan (129_nucleo y 144_nucman: respaldos; 131_rutas: pines de peligros; 137/140_anuncios: zona peligrosa) fallan igual con `dist9-e-antes`: son de otros paquetes.
- `revisar.py` sin errores, `humo.py` 0 errores, `textos.py estado` 0 faltan. `regresion.py`: idéntico con y sin el paquete E (la flecha no está en sus capturas; las 11 diferencias desde la 1.4.6 son de otros).
- Lo visible, comparado: en 22 de los 30 viajes la flecha dice lo mismo al empezar; los 8 distintos son donde la ruta de Alfa va por otro lado que el motor del banco (p. ej. Forjaz a Pico Nidal: «Vuelo a Pico Nidal» en vez de «Vuelo a Chillwind Camp»; Menethil a Auberdine: el barco directo en vez de volar a Costasur), con el mismo aspecto.

## CPU (`perfil.py --flecha --veces 7`, ms de la flecha en 300 cuadros, mínimo / mediana)

| Escena | Antes | Ahora |
|---|---|---|
| caminando derecho | 4.0 / 4.2 | 3.4 / 4.8 |
| a la torre del zepelín (ruta con tramos) | 5.6 / 6.0 | 5.6 / 6.2 |
| esperando en el muelle (tarjeta) | 3.9 / 4.4 | 3.7 / 4.5 |
| al maestro de vuelo | 5.0 / 5.6 | 4.6 / 5.7 |

Basura igual (2237 / 2593 / 1135 / 2804 KB contra 2237 / 2591 / 1138 / 2825). Los totales de los cuadros, iguales o menos. Por muestra, `V.Muestra` cuesta ~1 µs más que `Nav.Sample` (banco); para no pagar más: el Nav del motor se guarda una vez, la delegación se decide por tramo, el piso solo se pregunta al leerlo, el camino propio se arma una vez por tramo y «lo que queda» se precalcula.

## sin_polestar (`--contar`: nada sube)

motor: Navegación 175 → 100 (Arrow.lua 94 → 22, Alerts.lua 8 → 5; lo demás es GuideFrame/Options/Dungeons/Toast, no míos); motor: Compatibilidad 88 → 82 y Núcleo del motor 314 → 285 (parte de eso, ns.Compat/ns.Transit/ns.GuideShown/FormatDistance de la flecha y los avisos). Total 5286 → 4585 con los demás paquetes. No corrí `--aceptar`.

## Revisar en el juego

1. Un viaje con vuelo y barco (El Cruce → Bahía del Botín): la tarjeta del grifo en el maestro, «Toma el barco a …» en el muelle, la cuenta de la salida (horario del motor) y la placa al llegar.
2. Entrañas: la caminata al zepelín con el elevador (debe seguir saliendo la tarjeta del elevador: la guía el motor porque camina al mismo lugar).
3. `/reload` a bordo de un barco o zepelín: la flecha sigue en el mismo tramo.
4. La piedra: placa «Usa tu piedra de hogar» y el botón seguro de la piedra con una ruta de Alfa.
5. Los nombres en tu idioma en las tarjetas (el muelle se aprende la primera vez que te paras en él).
6. Parado y montado con montura épica: «≈ … montado» con tu velocidad (después de montar una vez).
