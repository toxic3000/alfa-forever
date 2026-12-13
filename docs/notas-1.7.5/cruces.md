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
  - así que el motor pasa a la siguiente parte de la ruta, que está del otro lado del mar (Marjal Revolcafango,
    la 1168), regresa en el 40 por la 621 y vuelve a cruzar en el 41.
- **Celeste de la Alianza (−1).** El banco se ahorra una ida y vuelta del plan (niveles 51-52), pero ya en
  el 60 cruza para entregar una misión que el plan entregaba antes.

Arreglo posible (en el motor, no en `guias.py`): antes de cruzar el mar a la siguiente parte, tomar la caza que
quede en esta parte aunque sea de más de un nivel. Necesita el visto bueno de Toxic: cambia cómo te lleva la
guía en el juego.
