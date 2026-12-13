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

## Punto 2: el final (50-60) de las diez razas

`BANCO_CRUCES=1` con las diez razas (todas llegan al 60 sin errores) y las estancias del plan desde el 49 (horas
y pasos de cada una, de `guias.py`):

| Raza | Cruces (banco / plan) | Desde el 50 | Estancias del plan desde el 49 |
|---|---|---|---|
| Humano | 11 / 11 | 2 | K 15,9 h · E 17,0 h · K 12,4 h |
| Enano | 14 / 14 | 5 | K 8,8 h · **E 1,6 h** · K 3,3 h · E 9,1 h · K 15,7 h · E 7,1 h |
| Gnomo | 12 / 12 | 3 | K 10,8 h · E 8,0 h · K 14,3 h · E 7,9 h |
| Elfo de la noche | 12 / 12 | 4 | K 9,9 h · E 11,3 h · K 9,0 h · **E 0,7 h** · K 11,2 h |
| Orco | 13 / 13 | 3 | K 15,1 h · E 10,0 h · K 12,7 h · E 7,4 h |
| Trol | 13 / 13 | 3 | igual que el orco |
| Tauren | 12 / 12 | 2 | K 21,0 h · E 11,7 h · K 12,5 h |
| No muerto | 13 / 13 | 2 | K 12,1 h · E 21,7 h · K 11,4 h |
| Celeste (Horda) | 14 / 14 | 2 | K 15,4 h · E 9,2 h · K 20,4 h |
| Celeste (Alianza) | **14 / 13** | **8** | K 4,3 h · **E 2,2 h** · K 7,5 h · E 4,7 h · K 7,6 h · **E 0,6 h** · K 12,7 h |

(K = Kalimdor, E = Reinos del Este.)

- Siete razas terminan bien: estancias largas, de 7 horas o más.
- Tres van y vienen en el plan: el elfo y el celeste de la Alianza cruzan en el 57 a las Tierras de la Peste por
  menos de una hora (la cadena 5210/5246, lo mismo en los dos) y vuelven a Kalimdor; el enano cruza en el 51 por
  1,6 h y vuelve.
- En las tres, la estancia de después del viaje corto es del mismo continente que la de antes, y lo que trae ya es
  de tu nivel: con la causa 2 resuelta (antes de cruzar, lo de tu nivel de este lado), el motor junta las dos y
  cruza una vez. No hace falta volver a pensar las rutas (1 h 40 min): basta el motor.

## Puntos 3 y 4: la prueba y el arreglo

**Lo que se quedó** (`src/Alfa_Rutas/AlDia.lua`, `siguiente()` y `entrada()`):

1. **La ruta sigue desde donde ibas.** El motor recuerda la estancia donde entró por la ruta (`g.desde`, como
   `g.va`; «Empezar desde este paso» y «Ponerte al día» lo cambian o lo borran). «Lo de la misma zona» ya no la
   mueve: al acabar una estancia vieja (o una de más adelante), la ruta sigue desde `g.desde`, no desde esa parte.
   Era la causa 2: en el 55 y el 57 el celeste volvía a recorrer la ruta desde la parte 1 o la 3 y cruzaba a lo que
   quedó en las partes viejas del otro lado del mar.
2. **Antes de cruzar, lo de atrás de este lado.** Antes de la primera parte del otro lado del mar, lo que quedó de
   tu nivel en las partes de atrás de este lado (si no, volverías por ello).
3. **Al final de la ruta, primero este lado** (`entrada(a, E, aca)`): lo que queda se recoge de este lado del mar
   antes que del otro, aunque rinda menos; se cruza una vez. Era la causa 3: en el 60 cruzaba tres veces.

**Lo que se probó y no se quedó:**

- *Todo lo de tu nivel de este lado antes de cruzar, también lo de partes de más adelante.* Del celeste salió peor
  (15 cruces y 39 % de caza): lo que la ruta deja para el otro lado se quedaba gris, y el orco y el trol hacían 44
  misiones menos (36 % de caza, el tope es 35 %).
- *Juntar las visitas cortas* (una parte del otro lado al mismo nivel entre dos de este lado): en el elfo y el celeste
  lo que sigue es Silithus, 11 horas hasta el 59, y lo de las Tierras de la Peste hecho al final ya no daba
  experiencia (35 % de caza); midiendo lo que sigue con los segundos del plan (4 horas o menos) solo quedaba el enano,
  y lo que sigue a su visita depende de ella: cruzaba lo mismo y caminaba 26 km más. Esas visitas las pensó la
  ruta y se pagan: se quedan.

**La prueba** `tools/banco/prueba_176_sin_ir_y_venir.lua` (dos guías inventadas, nivel 57): de vuelta en una zona
vieja la ruta sigue desde donde ibas, y al final lo de este lado va antes de cruzar. Con la 1.7.5 cruza 4 veces en
cada una; ahora, 3.

**Las diez razas en el banco** (`BANCO_CRUCES=1`, misiones / % de caza / km a pie / cruces):

| Raza | 1.7.5 | 1.7.6 |
|---|---|---|
| Celeste (Alianza) | 749 · 35 % · 1272 km · 14 | **751 · 34 % · 1254 km · 12** (del 50 al 60: 8 → 6) |
| Las otras nueve | — | idénticas a la 1.7.5 |

Del 50 al 60 el celeste de la Alianza cruza en el 52, 54 y 55 (como su plan), en el 57 (la visita a las Tierras de
la Peste que pensó la ruta) y una vez en el 60 por lo último que quedó.
