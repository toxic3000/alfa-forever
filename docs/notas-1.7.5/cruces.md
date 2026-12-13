# 1.7.5 · Punto 1: guias.py cuenta los cruces como el banco

## Lo que pasaba

En la 1.7.4 la ruta nueva del no muerto pasó la revisión de `guias.py` con 10 «barcos» y en el banco
(`prueba_150_jugador`) cruzó el mar 15 veces, una más que el tope de 14. Se regresó a su ruta de la 1.7.3.

Había dos cuentas distintas:

- `guias.py --revisar` contaba solo los pasos de barco (`B`) de la guía escrita, y el resumen
  (`tools/guias_resumen.json`) solo decía `barcos`.
- El banco (`ir` en `prueba_150_jugador.lua`) cuenta **cada cambio de continente** (0, 1 y 2991): el barco, el
  zepelín, la piedra de hogar o lo que sea. El planificador de `guias.py` ya contaba así en su costo
  (`Jugador.cruces`, con la piedra), pero eso no se veía en ningún lado.

## Lo que cambió

- `--revisar` sigue el recorrido de la guía escrita y cuenta cada cambio de continente, como el banco
  (`cont` junto a `andar_paso`). El tope (`TOPE_CRUCES = 14`) es el mismo.
- El resumen trae `cruces` (lo que contó el plan) además de `barcos`.
- Guardián nuevo en `--revisar`: la guía escrita debe cruzar las mismas veces que contó el plan
  («la guía cruza de continente N veces y el plan contaba M»). Con la cuenta vieja falla en las 10 razas
  (10 problemas: 8-11 contra 11-14); con la nueva, 0.
- El banco dice las dos cuentas en una línea: `MEDIDA CRUCES <raza>: el banco N, el plan M`, y avisa
  cuando el motor no siguió el orden del plan.

## Cómo quedan (guías de hoy)

| Raza | Barcos (cuenta vieja) | guias.py (nueva) | Banco |
|---|---|---|---|
| Humano | 9 | 11 | 11 |
| Enano | 10 | 14 | 14 |
| Gnomo | 11 | 12 | 12 |
| Elfo de la noche | 8 | 12 | 12 |
| Celeste (Alianza) | 10 | 13 | 12 |
| Orco | 8 | 13 | 13 |
| Trol | 8 | 13 | 13 |
| Tauren | 8 | 12 | 14 |
| No muerto | 10 | 13 | 13 |
| Celeste (Horda) | 9 | 14 | 14 |

La ruta nueva del no muerto de la 1.7.4 ahora da 14 en `guias.py` (antes 10) y 15 en el banco.

## Lo que queda: el motor no siempre sigue el orden del plan

En 8 de 10 razas las dos cuentas ya son iguales. En las otras dos la diferencia no es de cuenta: la guía de
nivel sigue al jugador (`Alfa_Rutas/AlDia.lua`) y en el juego no va en el orden del plan.

- **Tauren (+2).** En el plan, a los 40,3 caza hasta el 41 en el Pantano de las Penas (`S41`) y luego toma la
  621 (nivel 44) en Tuercespina. El jugador del banco llega a esa parte en el 39: el motor deja la caza para el
  final de cada guía y gana menos que el plan. En el 39:
  - la 621 «espera a que subas» (`aLaMano`: más de `P.DIF_TOPE = 4` niveles arriba);
  - la caza de dos niveles no se toma (`siguiente` solo caza si `n <= nivel + 1`);
  - lo de Kalimdor que sigue en la ruta es del 41 (no «de tu nivel», `ALTO = 1`), así que el motor busca en toda la
    ruta lo que más rinda (`entrada`, segunda vuelta) y lo encuentra del otro lado del mar (Marjal Revolcafango, la
    1168); regresa en el 40 por la 621 y vuelve a cruzar en el 41.
- **Celeste de la Alianza (−1).** El banco se ahorra una ida y vuelta del plan (niveles 51-52), pero ya en
  el 60 cruza para entregar una misión que el plan entregaba antes.

## Punto 9 (lo pidió Toxic): el motor caza en este continente antes de cruzar el mar

`siguiente` (`Alfa_Rutas/AlDia.lua`), cuando en la parte de la ruta donde estás ya no queda nada que hacer,
solo tomaba una caza de un nivel (`n <= nivel + 1`). Si no la había, pasaba a la parte que sigue o a `entrada`, y
en su segunda vuelta `entrada` toma lo que más rinda en cualquier lado, también del otro lado del mar. Ahora, antes
de dejar la parte donde estás, también toma su caza de hasta `Ad.CAZA_AQUI = 2` niveles **si en esta parte queda
una misión que solo espera tu nivel y que tendrás al terminar esa caza** (`esperaNivel`: tomarla o hacerla te pide
más nivel, o es de más de `P.DIF_TOPE` niveles arriba). La caza de un nivel sigue yendo primero, y al subir, lo que
ya se puede tomar vuelve a ir antes que seguir cazando.

La primera versión cazaba aunque no quedara nada esperando. En el celeste de la Alianza eso cazaba de más antes de
cruzar, y cruzar primero para hacer misiones rinde más que cazar. Por eso pide la misión que espera.

**El banco caza un nivel a la vez** (`prueba_150_jugador`, `cazar(min(o.nivel, nivel + 1))`), como en el juego: al
subir, la guía vuelve a escoger. Hasta la 1.7.4 cazaba de un jalón hasta el nivel del paso, y con la regla nueva eso
contaba de más (el celeste de la Alianza subía a 37 % de caza y rompía el tope de 35 %).

Pruebas: `tools/banco/prueba_175_menos_mar.lua`, una guía inventada como la del tauren (el Pantano, la caza hasta
el 41, Bahía del Botín y Marjal Revolcafango):
- Con la 1.7.4 el recorrido es `A990101 H990101 E990101 A990103 H990103 E990103 S40 A990102 …` (2 cruces); con el
  arreglo, `… E990101 S40 A990102 H990102 E990102 S41 A990103 …` (1 cruce).
- Si la de Bahía del Botín ya está entregada (nada espera aquí), cruza de una vez; la primera versión de la regla
  cazaba dos niveles antes.

### Lo que mide el banco (10 razas, cazando un nivel a la vez)

| Raza | Cruces 1.7.4 → 1.7.5 | A pie (km) 1.7.4 → 1.7.5 | Caza |
|---|---|---|---|
| Humano | 11 → 11 | 1309 → 1309 | 33 % → 33 % |
| Enano | 14 → 14 | 1331 → 1331 | 34 % → 34 % |
| Gnomo | 12 → 12 | 1381 → 1381 | 33 % → 33 % |
| Elfo de la noche | 12 → 12 | 1312 → 1313 | 34 % → 34 % |
| Orco | 13 → 13 | 1155 → 1155 | 31 % → 31 % |
| Trol | 13 → 13 | 1161 → 1161 | 31 % → 31 % |
| Tauren | **14 → 12** | **1119 → 1085** | 32 % → 32 % |
| No muerto | 13 → 13 | **1166 → 1131** | 32 % → 32 % |
| Celeste (Alianza) | **12 → 14** | **1297 → 1272** | 35 % → 35 % |
| Celeste (Horda) | 14 → 14 | 1158 → 1161 | 31 % → 32 % |
| **Total** | **128 → 128** | **12 389 → 12 299** | igual |

Los cruces suman lo mismo, se camina 90 km menos y se caza igual. En el celeste de la Alianza la regla dispara en
el 50 (la 5903 de las Tierras de la Peste del Oeste espera su nivel): caza ahí, la toma y cruza en el 52. Pero la
ruta vuelve a ese continente de todos modos, y del 56 al 58 va y viene por cadenas que se hacen en un continente y
se entregan en el otro (5246, 5168, 1124). Eso ya pasaba con el motor de la 1.7.4, en otro orden: es el siguiente
problema del motor (apuntado para después), no de la caza.
