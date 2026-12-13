# 1.7.5 · Puntos 2 y 3: pensar otra vez con el cruce de mar más caro

## Lo que se corrió

`python -I tools/guias.py --pensar --solo=humano,enano,orco,nomuerto` (47 min, 16 tareas, con otra sesión
ocupando la PC) con el peso del cruce al doble del de la 1.7.4:

- en la búsqueda (`HACES`): 10000/10000/18000/14000 → 20000/20000/36000/28000;
- en la pulida (`FASES`): 5000 y 7000 → 10000 y 14000.

El tope (`TOPE_CRUCES` y `CRUCES_META`) se quedó en 14. El planificador solo cambia una ruta si la nueva le sale más
barata con esos pesos: el humano se quedó con la suya; enano, orco y no muerto salieron con una nueva.

Respaldos: `%TEMP%/guias_rutas_175_antes.json` (las de hoy), `%TEMP%/guias_rutas_175_pensadas.json` (con las tres
nuevas), `%TEMP%/guias_resumen_175_pensadas.json`.

## Plan (guias.py, con los datos de hoy)

| Raza | h | % caza | h viaje | km a pie | estancias | chicas | cruces | vuelos | rodeos | misiones |
|---|---|---|---|---|---|---|---|---|---|---|
| Enano | 132,3 → 132,5 | 39,9 → 39,3 | 39,3 → 40,5 | 919 → 945 | 147 | 27 → 22 | 14 → 13 | 79 → 75 | 2 → 6 | 777 → 812 |
| Orco | 126,5 → 127,8 | 39,0 | 31,1 → 33,7 | 747 → 770 | 119 → 118 | 13 | 13 → 12 | 74 → 79 | 0 | 632 → 664 |
| No muerto | 128,4 → 129,4 | 39,0 | 33,2 → 34,4 | 784 → 796 | 127 → 132 | 17 → 22 | 13 → 10 | 70 → 74 | 1 | 663 |

## Banco (prueba_150_jugador con el motor de la 1.7.5, 0 errores)

| Raza | Cruces | Misiones | % caza |
|---|---|---|---|
| Enano | 14 → 13 | 735 → 773 | 34 → 33 |
| Orco | 13 → 12 | 626 → 642 | 31 → 32 |
| No muerto | 13 → 11 | 634 | 32 |

(El banco no vuela en grifo y cuenta en recta: el tiempo lo mide el plan.)

## Lo que dice

Cruzar menos cuesta tiempo: el orco tarda 1,3 h más por un cruce menos y el no muerto 1 h más por tres. El enano
tarda casi lo mismo (+0,2 h), cruza una vez menos y hace 35 misiones más, pero suma 4 caminatas con rodeo y 1,2 h
más de viaje. Con el criterio de la 1.7.4 (no más de 0,5 h de más, no cruzar más, no cazar más, no más rodeos),
ninguna entra: los cruces de las rutas de hoy se pagan solos. Los pesos de `guias.py` regresaron a los de la 1.7.4.

## Decisión (Toxic, 13/12)

Las rutas de hoy en las cuatro razas. `tools/guias_rutas.json` no cambia en la 1.7.5: lo que cambia es el motor (la
guía caza en este continente antes de cruzar el mar, `cruces.md`).
