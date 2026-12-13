# 1.7.6 · Punto 1: dónde va y viene el celeste de la Alianza

`BANCO_RAZAS=Skyborne BANCO_CRUCES=1` (cada cruce) y `BANCO_PASOS=54` (cada paso desde el 54, nuevo en
`prueba_150_jugador.lua`), con el motor de la 1.7.5.

## Lo que hace el banco

El celeste de la Alianza cruza 14 veces (el plan, 13); 8 son del 52 al 60. El de la Horda cruza 2 veces en ese
tramo.

| Continente | Niveles | Pasos | Cruza por |
|---|---|---|---|
| Kalimdor | 54-55 | 90 | aceptar 1560 |
| Reinos del Este | 55-56 | 80 | aceptar 5152 |
| Kalimdor | 56-57 | 47 | aceptar 8285 |
| Reinos del Este | 57 | 35 | hacer 5168 (Tierras de la Peste del Este) |
| Kalimdor | 57-58 | **7** | hacer 6805 (Silithus) |
| Reinos del Este | 58 | **9** | entregar 5246: la cadena de las Tierras de la Peste (5246-5248, 5168, 5206, 5941) |
| Kalimdor | 58-60 | 26 | entregar 1124 |
| Reinos del Este | 60 | **1** | entregar 626 (el cofre de Cortello, en Tierras del Interior) |

## Las tres causas

1. **El plan ya va y viene.** `guias.py` cruza 7 veces del 50 al 57: estancias de 4,3 / 2,2 / 7,5 / 4,7 / 7,6 /
   **0,6** / 12,7 h. La de 0,6 h es en el 57: cruza a las Tierras de la Peste por 9 misiones que tomar y 12 que
   entregar, y vuelve a Kalimdor.
2. **El motor cruza con cosas de este lado por hacer.** `siguiente()` (AlDia.lua) recorre las partes de la ruta
   en su orden: si en la parte donde estás no queda nada, la siguiente es la del otro lado del mar, aunque una parte
   posterior de ESTE lado ya tenga algo que se puede hacer. En el 57 estaba en los Reinos del Este con lo que había
   dejado del 54-55; esa parte se acabó, la que sigue era Kalimdor (7 pasos) y la cadena de las Tierras de la Peste,
   que ya se podía entregar, era la parte de después.
3. **Lo que quedó muy atrás se recoge cruzando el mar.** El cofre de Cortello (626) se toma en el Marjal
   Revolcafango y se entrega en Tierras del Interior; la ruta lo pensó para el 52-53. El banco lo tomó en el 57 y, ya
   en el 60, cruzó solo para entregarlo (`entrada()` en su segunda vuelta ignora el nivel y puede cruzar).
