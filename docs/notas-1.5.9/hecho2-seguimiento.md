# Equipo seguimiento (segunda ronda): lo hecho en la 1.5.9

## Qué estaba mal

El paso de ahora era siempre **el primero que faltaba de la lista**. A un jugador de nivel 35 parado en Costasur lo
mandaba a «Vuela al punto marcado», a entregar en Forjaz lo que no lleva y a las misiones de nivel 30 del principio.

## Antes y después (con las guías de hoy; las nuevas de rutas todavía no llegan)

Jugadores que abren su guía a medias (12, 22, 35, 47 y 55, los dos bandos, 40 metas cada uno):

| | antes (400 metas) | ahora (400) |
|---|---|---|
| metas que solo son viaje | 48 | **0** |
| metas imposibles | 99 | **0** |
| metas grises | 10 | **0** |
| cambios de zona por cada 10 metas | 1,2 | **0,4** |
| km en total | 464 | **248** |
| veces que baja el % | 0 | 0 |

El caso de Toxic (35, Costasur, 40 metas): de 9 cambios de zona a 2. El 1-60 de punta a punta (`prueba_150_jugador`)
queda parejo: cruces de mar 7-9 → 8-11, caza 29-32 % → 29-33 %, 1600-1700 km → 1510-1850 km (el elfo de la noche es el peor).

## Qué cambió

| # | Qué | Dónde |
|---|---|---|
| 1 | El viaje no es una meta: volar, el barco y la piedra nunca son el paso de ahora ni cuentan en el avance | `MotorPasos` (`DeViaje`, `SoloViaje`) |
| 2 | La guía va contigo: entra por la estancia de tu nivel, no se va hasta acabar la zona, deja atrás lo gris y lo imposible; a menos de 60 yd se aprovecha | `AlDia` (entero) |
| 3 | El rastreador: «AHORA · ZONA», la meta una vez, cómo llegas con las palabras de la tarjeta de viaje y «Luego: …». Sin «N de M pasos» en lo que no va en orden | `Rastreador` |
| 4 | La flecha dice lo de ahora aunque el siguiente paso sea con el mismo PNJ, y lleva la altura en todos los casos | `MotorFlecha` |
| 5 | Al acabar sigue sola con la guía de tu nivel; con 12 abiertas, la que se va es la terminada | `Rastreador` (`seguirSolo`, `laQueToca`) |

«Seguirla en su orden» (menú de la guía) la deja como antes; «Ponerte al día» vuelve a escoger.

**Cambia de fábrica:** `behavior.guideEnd`, de «ask» a «continue». Falta `python -I tools/fabrica.py --aceptar`. Quien ya
tenía «ask» guardado lo conserva.

## Pruebas

`prueba_159b_seguimiento` (23 pasos: 47 errores con lo de antes, 0 ahora) y `prueba_159b_seguimiento_jugadores`.

Pedían lo de antes y se pusieron al día: `137b_notificaciones`, `150_motor_guias`, `156_guias` (G2),
`159_bugs_ajustes` y `159_bugs_desbloquear`.

## Pendiente

- Medir otra vez con las guías de rutas. El título («Vega de Tuercespina · 30-40» estando en Arathi) sale de ahí.
- `prueba_botones`: «Seguir avisando» (`Nucleo/Momentos.lua:1729`) sale como botón sin efecto en «Te perdiste esto». Solo
  pasa con mis archivos puestos, pero el aviso es de Pesca y el botón ya era mudo: cambió el orden del recorrido.
- `prueba_156_datos` y `149_viaje` fallan a ratos por tiempo con la PC ocupada, igual con lo de antes.
- `159_recorrido` con las 6 razas: el no-muerto da 1 «flecha hacia atrás» (del seguidor). Con las dos de fábrica pasa.
- `Mundo/Siguientes.lua` (los puntos que siguen en el mapa) todavía va por el orden de la lista.
- «Saltar las misiones grises» ya casi no hace nada en las guías de nivel.
- Fuera de mis archivos: una línea en `Rutas/Restablecer.lua`.
