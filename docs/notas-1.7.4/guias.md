# 1.7.4, las guías 1-60 al día

Puntos 1 a 4 de la 1.7.4 («Guías al día»). Lo que se hizo, lo que se midió y lo que se decidió.

## 1. Lo aprendido de Forever en el juego

`.venv/Scripts/python -I tools/aprende.py` (solo lee lo guardado del juego) y `python -I tools/datos.py`: 3 personajes,
1 objeto del mundo y el botín de 14 criaturas más. Armar los datos dos veces da lo mismo (`Metas.lua` igual).

## 2. Las caminatas, medidas otra vez

`.venv/Scripts/python -I tools/guias_caminos.py` con el mapa a pie de la 1.7.3: 38 s, 1 127 puntos de paso
(Este 526 → 528, Kalimdor 598 → 597). Uniones sin camino: Este 14 → 0, Kalimdor 84 → 78. `guias.py --revisar` ya no
avisa que el terreno cambió.

Solo con esto (las rutas de la 1.7.3 jugadas con los datos y las caminatas de hoy) cambia poco:

| Raza | h | % caza | h viaje | km a pie | estancias | chicas | barcos | vuelos | rodeos | misiones | pasos | nivel |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A/celeste | 131.9 → 131.8 | 39.1 | 39.8 → 39.7 | 952 → 955 | 146 | 28 | 10 | 74 → 70 | 1 → 2 | 799 | 1662 → 1657 | 60 |
| A/elfo | 131.9 → 131.7 | 39.9 | 39.1 → 38.9 | 910 → 906 | 148 | 28 | 10 | 74 → 72 | 2 | 792 | 1690 → 1688 | 60 |
| A/enano | 132.4 → 132.3 | 39.9 | 39.4 → 39.3 | 913 → 919 | 147 | 27 | 10 | 81 → 79 | 2 | 777 | 1672 → 1670 | 60 |
| A/gnomo | 132.4 → 132.3 | 39.9 | 39.4 → 39.3 | 913 → 919 | 147 | 27 | 10 | 81 → 79 | 2 | 777 | 1661 → 1659 | 60 |
| A/humano | 131.8 → 131.5 | 39.5 | 39.7 → 39.4 | 939 → 927 | 144 | 26 → 25 | 9 | 75 → 76 | 3 | 794 | 1642 → 1641 | 60 |
| H/celeste | 127.9 | 39.0 | 32.9 | 782 → 782 | 128 | 17 | 9 | 76 → 75 | 2 → 3 | 660 | 1485 → 1484 | 60 |
| H/nomuerto | 128.4 | 39.0 | 33.1 → 33.2 | 786 → 784 | 127 | 16 → 17 | 9 → 10 | 69 → 70 | 1 | 663 | 1472 | 60 |
| H/orco | 126.6 → 126.5 | 39.0 | 31.2 → 31.1 | 750 → 747 | 119 | 12 → 13 | 8 | 75 → 74 | 0 | 632 | 1453 → 1452 | 60 |
| H/tauren | 127.9 → 127.8 | 39.0 | 33.4 → 33.3 | 787 → 784 | 125 | 11 | 8 | 78 → 77 | 2 | 654 | 1488 → 1486 | 60 |
| H/trol | 126.5 → 126.4 | 39.0 | 31.1 → 31.0 | 748 → 745 | 119 | 12 → 13 | 8 | 75 → 74 | 0 | 632 | 1452 → 1451 | 60 |

## 3. Pensar la ruta de cada raza

`python -I tools/guias.py --pensar`: 1 h 38 min (21:42 a 23:20), 40 rutas (10 razas × 4 maneras de empezar) en 13
núcleos. Por costo (horas más lo que a nadie le gusta: cazar, cambiar de zona, cruzar el mar), todas las razas
encontraron una ruta mejor que la suya de la 1.7.3 pulida con los datos de hoy.

## 4. Raza por raza: solo entra si no empeora

El costo no es lo que ve el jugador. Comparadas con la misma cuenta (las rutas de la 1.7.3 jugadas hoy contra las
nuevas):

| Raza | h | % caza | h viaje | km a pie | estancias | chicas | barcos | vuelos | rodeos | misiones | pasos | nivel |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A/celeste | 131.8 → 132.9 | 39.1 → 39.0 | 39.7 → 41.0 | 955 → 952 | 146 | 28 → 26 | 10 → 12 | 70 → 73 | 2 → 5 | 799 → 805 | 1657 → 1669 | 60 |
| A/elfo | 131.7 → 130.8 | 39.9 → 39.7 | 38.9 → 38.7 | 906 → 912 | 148 → 147 | 28 → 27 | 10 → 8 | 72 → 75 | 2 | 792 → 806 | 1688 → 1691 | 60 |
| A/enano | 132.3 → 131.9 | 39.9 → 39.1 | 39.3 → 40.4 | 919 → 945 | 147 | 27 → 25 | 10 → 12 | 79 | 2 → 4 | 777 → 808 | 1670 → 1689 | 60 |
| A/gnomo | 132.3 → 130.9 | 39.9 → 39.3 | 39.3 | 919 → 932 | 147 | 27 → 26 | 10 → 11 | 79 → 71 | 2 → 3 | 777 → 815 | 1659 → 1686 | 60 |
| A/humano | 131.5 | 39.5 → 39.0 | 39.4 → 40.0 | 927 → 916 | 144 | 25 | 9 → 13 | 76 → 82 | 3 → 2 | 794 → 821 | 1641 → 1705 | 60 |
| H/celeste | 127.9 → 128.6 | 39.0 | 32.9 → 34.3 | 782 → 812 | 128 → 124 | 17 → 12 | 9 | 75 → 78 | 3 → 2 | 660 → 664 | 1484 → 1480 | 60 |
| H/nomuerto | 128.4 → 127.7 | 39.0 | 33.2 → 32.9 | 784 → 789 | 127 → 113 | 17 → 14 | 10 | 70 → 73 | 1 | 663 → 651 | 1472 → 1469 | 60 |
| H/orco | 126.5 → 127.7 | 39.0 | 31.1 → 32.3 | 747 → 753 | 119 → 124 | 13 → 12 | 8 → 10 | 74 → 75 | 0 → 1 | 632 → 651 | 1452 → 1482 | 60 |
| H/tauren | 127.8 → 128.2 | 39.0 | 33.3 → 32.7 | 784 → 782 | 125 → 115 | 11 → 10 | 8 | 77 → 70 | 2 | 654 → 666 | 1486 → 1482 | 60 |
| H/trol | 126.4 → 126.8 | 39.0 | 31.0 → 31.4 | 745 → 741 | 119 → 117 | 13 → 14 | 8 → 9 | 74 → 63 | 0 → 2 | 632 → 652 | 1451 → 1464 | 60 |

Los «barcos» son todos cruces de mar (Menethil, Auberdine, Bahía del Botín, Tanaris y los zepelines; ninguno es el
tranvía). La regla: la nueva entra si no tarda más de media hora más, no cruza más el mar, no caza más y no suma más de
un rodeo; o si ahorra una hora o más cruzando a lo más una vez más.

| Raza | Entra | Por qué |
|---|---|---|
| Alianza celeste | la de antes | la nueva tarda 1,1 h más, cruza 2 veces más y suma 3 rodeos |
| Elfo | **la nueva** | 0,9 h menos, 2 cruces menos, más misiones |
| Enano | la de antes | 0,4 h menos pero cruza 2 veces más y suma 2 rodeos |
| Gnomo | **la nueva** | 1,4 h menos y menos caza (un cruce y un rodeo más) |
| Humano | la de antes | mismas horas y cruza 4 veces más |
| Horda celeste | la de antes | la nueva tarda 0,7 h más |
| No muerto | la de antes | la nueva ahorra 0,7 h y 14 cambios de zona, pero en `prueba_150_jugador` cruza de continente 15 veces (la de antes, 13; tope 14) |
| Orco | la de antes | la nueva tarda 1,2 h más y cruza 2 veces más |
| Tauren | **la nueva** | 10 cambios de zona menos por 0,4 h más; mismos cruces y rodeos |
| Trol | la de antes | cruza una vez más sin ahorrar tiempo |

`tools/guias_rutas.json` lleva una raza por línea: las tres nuevas y las siete de antes. `guias.py` las juega con los
datos de hoy (0 problemas en `--revisar`). Lo que la versión siguiente puede probar: pensar otra vez con el cruce de mar
más caro (`PESA_CRUCE` de `HACES`) para humano, enano y orco.

### Lo que dijo el banco

`prueba_150_jugador` juega cada raza del 1 al 60 y cuenta cada cambio de continente (barcos, zepelines y lo que la
guía pide del otro lado), no solo los pasos de barco que cuenta `guias.py`:

| Raza | 1.7.3 | nueva |
|---|---|---|
| Elfo | 14 | 12 |
| Gnomo | 14 | 12 |
| Tauren | 14 | 14 |
| No muerto | 13 | 15 (pasa el tope: se queda la de antes) |

## 5. Si vas a media guía

`src/Alfa_Rutas/MotorPasos.lua` (`heredarOmitidos`): en una guía de nivel rehecha, lo omitido de un paso que ya no
existe así pasa a los pasos de hoy que hagan esas misiones (entero si todo estaba omitido, si no meta por meta); ir,
volar y la piedra solo con su misma clave; lo de pasos que ya no existen se borra. Las guías que Alfa arma al momento
no cambian. Prueba `tools/banco/prueba_174_guias_al_dia.lua`: falla con HEAD (5 errores) y diez jugadores a media guía
con lo hecho en las guías de la 1.7.3 (`tools/banco/referencia/guias173.lua`, de `tools/guias_antes.py` sobre
`tools/banco/volcar_guias.lua`) abren las de hoy desde su pestaña y su `g.va` de antes.

En el juego de Toxic: guías 3 y 4 de humano, ningún paso omitido; su `g.va` («P0~308», «V16~257») ya no existe y
«Ponerte al día» lo ubica por su nivel y su zona.

## 6. La revisión completa: «lo de fondo cede»

`prueba_170_ceder.lua` falló una vez en `prueba.py` («algo se quedó urgente para siempre»). Con la PC llena (20 copias
a la vez) fallaba 2 de 20 con la 1.7.4 y 1 de 20 con la 1.7.3: no era de esta versión. La prueba miraba lo urgente
en el mismo cuadro en que el índice de raros acababa, y a veces la Enciclopedia aún se armaba en ese cuadro. Ahora
espera hasta 10 cuadros y dice quién seguía urgente: 40 de 40 bien con la PC llena (en 4, «enciclopedia» se soltó en
4 cuadros), y una copia que deja algo urgente en cada cuadro sigue fallando.

## 7. La revisión completa: «la ruta más corta»

`prueba_170_optimo.lua` («la ruta salió sin acabar de medir los caminos») falló en la segunda vuelta de `prueba.py`
con otro programa usando 47-74 % del procesador. Con 8 copias de cada versión a la vez falló 8 de 8 con la 1.7.4 y
8 de 8 con la 1.7.3: el medidor gasta 3 ms reales por cuadro y espera 8 s de juego, y con la PC ocupada no alcanza.
El mensaje ahora dice los segundos, así que `prueba.py` la cuenta como falla de tiempo y la repite sola (si Alfa fuera
lento, también fallaría sola). Sola: 3 de 3 bien.
