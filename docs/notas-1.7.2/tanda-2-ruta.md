# Tanda 2, «Tu ruta» (puntos 12 y 13) — 12/12/2026

## 12. Cuánto da «Tu ruta»
- **Base:** no lo decía en ningún lado. **Ahora:** en todas las que llevan misiones: «5,580 de experiencia · 4 misiones cerca»
  bajo «Tu ruta: 9 paradas, unos 26 min» (Inicio), y en «N misiones listas para entregar» (Mis misiones).
- Es la experiencia de entregarlas (`M.XPMision`: la del juego si la llevas; si no, la de los datos con el castigo por nivel).
  Los enemigos del camino no se suman: eso sería un cálculo, no un dato. En el nivel más alto no sale.

## 13. Lo que da poco por lo que tarda, se ofrece
- **Regla** (`src/Alfa_Rutas/Rinde.lua`): una misión **por tomar** que suma más de 5 minutos a la ruta y en ese tiempo da menos
  de la mitad que cazar enemigos de tu nivel. Cuenta su experiencia y la de los enemigos que pide; el tiempo es el camino que te
  ahorras sin ella más lo que se tarda en hacerla.
- **Nunca se tocan** las que ya llevas, las que piden otra de la ruta ni la última que quede (pediste misiones: va la mejor).
- **Se ofrece una sola**, la que más rinde, en la línea de sugerencia del recuadro: «“Cabello de Bathran”: +6 min, +780 XP»
  con Sumar y su X. Si dices que no, no insiste. Si la tomas tú, ya es tuya y entra como cualquiera.
- **Medido** (`analisis172_rinde.lua`: 24 lugares, los dos bandos, niveles 7 a 44, 138 misiones):

  | | Antes | Ahora |
  |---|---|---|
  | Misiones que entran solas | 138 | 131 |
  | Tiempo de las 24 rutas | 940 min | 885 min |
  | Experiencia | 210,142 | 204,202 |
  | Experiencia por hora | 13,416 | 13,842 (+3 %) |

  **Es poco, y hay que decirlo:** casi todas las misiones cercanas sí valen la pena. Lo que quita son casos sueltos (175 de
  experiencia por 6 minutos en Molino Tarren).
- **Probado y descartado:** comparar contra el resto de la ruta (con tres mandados de paso, hasta una buena salía pobre) y
  escoger las misiones por lo que rinden en vez de por cercanía (la Alianza bajaba de 14,805 a 13,815 por hora: más camino).

## Qué mirar en el juego
- El tiempo de cada misión es un cálculo (25 s por enemigo). Si tu ruta tarda mucho más de lo que dice, esa es la cifra a corregir.

## Pruebas
- `prueba_172_rinde.lua` (falla con lo de antes). Las de la ruta de la 1.5.9, 1.7.0 y 1.7.1 pasan.
