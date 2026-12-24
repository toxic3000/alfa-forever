# 1.9.1 — Pruebas y calidad (44 a 50)

| # | Meta | Quedó | Cómo se midió |
|---|---|---|---|
| 44 | Reporte de antes y después | hecho | `antes-despues.md`, contra la 1.9.0 |
| 45 | Cobertura de 41 a 55 % | **85.4 %** (191 495 de 224 220 líneas) | `tools/cobertura.py --medir 900`, 24/12, 771 escenas, 7 299 s |
| 46 | motor/Rares 8 → 40 %, motor/Quests 27 → 40 % | 86 % y 89 % | la misma medición |
| 47 | Archivos que ninguna escena nombra, 37 → 15 | 8 | `cobertura.sin_nombrar()`, antes de las escenas `hueco` |
| 48 | Cuatro horas de juego: la memoria crece menos de 5 % | 75.1 → 75.2 MB (0.1 %) | `prueba_191_cuatro_horas.lua`, en el banco |
| 49 | Batería completa de 23 a 12 min | 12.3 min (738 s): casi | completa del 24/12, 8 a la vez, con media máquina |
| 50 | Textos que se salen del mapa en alemán y ruso: 0 | 0 cortados en 10 lenguas y 20 escenas | `tools/lenguas.py`, en la completa |

**Los porcentajes de 45 y 46 no se comparan con los de antes.** El 41 % (y el 47.6 % de en medio) salió de medir unas pocas
escenas; el 85.4 % sale de casi todas. No es que las pruebas hayan crecido al doble: antes se medía mal.
17 escenas pasaron del tope de tiempo con el medidor puesto y no cuentan, así que el número real es algo mayor. También lo
bajan unas 2 150 líneas de datos largos (`ServiciosDatos.lua`, `IndiceFilas.lua`) que no son código.

La medición es de antes de las escenas y los arreglos de abajo; no se repitió (tarda dos horas).

## Lo que ninguna escena corría

22 escenas nuevas (`prueba_191_hueco_*.lua`) entran por el camino del jugador a los tramos más grandes sin correr. Hallaron
15 fallas, cada una confirmada por una segunda revisión, y todas quedaron arregladas en la 1.9.1 con su comprobación en
`prueba_191_arreglo_{vistas,motor,resto}.lua` (fallan con el código de antes). La revisión de los arreglos halló 4 cosas más
(tres causadas por ellos), también corregidas.

## Queda apuntado

- Código que nadie llama (unos 98 sitios, según las búsquedas de los revisores): sin tocar.
- `RutaGrupo.lua`, `limpio()`: corta por bytes a propósito (mensaje entre jugadores) y puede partir una letra con acento.
- Los nombres que le faltan al juego solo se piden con la Enciclopedia abierta; el editor de planes manda ahí.
