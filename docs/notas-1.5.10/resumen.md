# 1.5.10: solo navegación

## La causa de Thandol
En el mapa a pie (Senderos) todo paso era de ida y vuelta: no existía saltar ni dejarse caer. Del puente al agua no había
paso, y el camino daba la vuelta por el otro lado del cañón (746 yd en el banco; 734 en la captura). Ahora: 45 yd.

## Qué cambió
- **Bajadas de un solo sentido** (`tools/senderos_saltos.py extraer | escoger | empacar`, del terreno del juego): al suelo
  (hasta 12 yd), al agua y de alto al agua honda. 8 153 en los tres mapas (3 530 + 4 512 + 111), en
  `Saltos<mapa>_<k>.lua` de cada franja. Pesan 50-60 yd cada una: solo se usan si de veras ahorran.
- **Atajos** entre puertas que aprovechan una bajada (`Atajos<mapa>.lua`, ~20 KB; los que salen de otro se podan).
- **Flecha**: «salta al agua» / «déjate caer aquí» a 30 yd. Si caminas 8 s junto a la bajada sin bajar, esa se veta y se busca otra.
- **Piso**: nadar o no nadar decide entre el puente y el agua. Los destinos con varios pisos llevan altura (`datos.py`, `varios_pisos`).
- **Tarjeta de viaje compacta**: dice qué muelle, torre o maestro de vuelo, si cabe.

## Medida del mundo (`python -I tools/senderos_medir.py rodeos 0 1`)
| | Reinos del Este (12 264 destinos) | Kalimdor (13 306) |
|---|---|---|
| Destinos con un rodeo cerca, antes → ahora | 2 760 → 2 423 | 2 934 → 2 573 |
| Piso dudoso | 555 → 400 | 680 → 501 |
| Piso equivocado | 173 → 169 | sin base de antes → 146 |

Los que quedan:
- Como la mitad son **subidas**: estás abajo y lo tuyo arriba (riscos, ciudades de pisos, del agua al muelle). La vuelta es real.
- Otra parte grande son **caídas de más de 12 yd**, que lastiman: no se proponen.
- Unos 250 por mapa, a la misma altura, con sierra o muralla en medio.
- **Cerrados de verdad:** Dalaran, el aeródromo de Forjaz, detrás de la Muralla de Cringris, el santuario de magos (por portal).
- **Sin resolver:** MacKreel (2696), su pedazo de puente no está en el mapa y lleva al agua de abajo; y 2878, sin unir.
El reparto viene de una corrida anterior, con las bajadas más baratas (2 407 y 2 570 rodeos); con los pesos finales cambia poco.

## Viajes
40 viajes largos de la Alianza: 38 ya con la mejor opción; 1 vuelo para ahorrar menos de 60 s. El tiempo falla 13 % en
la mediana. No se midió la Horda. 76 caminatas con paredes: llegan 65, igual que la 1.5.9; contra la pared 10,1 % → 9,0 %.

## Pruebas
`prueba_1510_thandol.lua` (5 pasos) falla con la 1.5.9 y pasa. **Ojo:** `prueba_159b_navegacion` se tocó: su caminante ahora
también sabe dejarse caer; sin eso fallaba en dos caminatas, porque el camino nuevo baja por ahí.
`serie150_rendimiento` (evaluar una guía, tope 0,55 ms) mide con el reloj de verdad: con WoW abierto da ~0,6 ms, y la 1.5.9 también.

Sin commit, sin instalar, sin publicar. Falta que Toxic camine `pruebas-juego.md`.

## Estado de `tools/prueba.py` (08/12)
**RESULTADO: todo bien**, con la PC libre y 6 a la vez (`ALFA_PRUEBA_HILOS=6`), sin mover ningún tope. Con juegos abiertos fallan
a ratos los topes de tiempo (evaluar una guía, un camino, la Enciclopedia); a la 1.5.9 le pasa igual.
