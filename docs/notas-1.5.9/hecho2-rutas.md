# 1.5.9, segunda vuelta: rutas (hecho)

Las guías 1-60 se pensaron de nuevo por estancias: llegas a una zona, tomas lo del pueblo, haces los objetivos, entregas y
te vas cuando ya no queda nada que valga. Ids, paquetes y formato, iguales.

## Antes y ahora

Estancias = veces que cambias de zona; (chicas) = de 3 pasos o menos. Lo de la izquierda, las guías de la 1.5.8.

| Raza | Estancias | Horas | De viaje | Misiones | Caza % | km (jugador del banco) | Cruces (banco) |
|---|---|---|---|---|---|---|---|
| Humano | 358 (210) → 144 (27) | 160.7 → 131.8 | 62.3 → 39.7 | 838 → 794 | 37.1 → 39.5 | 1690 → 1313 | 9 → 11 |
| Enano y gnomo | 348 (197) → 147 (28) | 164.1 → 132.4 | 61.5 → 39.4 | 775 → 777 | 40.2 → 39.9 | 1712 → 1328 | 11 → 14 |
| Elfo | 386 (234) → 148 (29) | 164.2 → 131.9 | 65.1 → 39.1 | 815 → 792 | 37.7 → 39.9 | 1756 → 1301 | 11 → 14 |
| Skyborne (A) | 369 (216) → 146 (28) | 160.9 → 131.9 | 62.2 → 39.8 | 826 → 799 | 38.3 → 39.1 | 1692 → 1327 | 15 → 14 |
| Orco y trol | 277 (135) → 119 (13) | 155.7 → 126.6 | 54.2 → 31.2 | 668 → 632 | 36.0 → 39.0 | 1506 → 1151 | 8 → 13 |
| Tauren | 313 (175) → 125 (11) | 158.7 → 127.9 | 57.2 → 33.4 | 683 → 654 | 35.7 → 39.0 | 1508 → 1160 | 10 → 14 |
| No muerto | 311 (170) → 127 (16) | 157.8 → 128.4 | 56.6 → 33.1 | 693 → 663 | 35.4 → 39.0 | 1498 → 1164 | 11 → 13 |
| Skyborne (H) | 314 (182) → 128 (17) | 158.4 → 127.9 | 55.9 → 32.9 | 690 → 660 | 38.0 → 39.0 | 1503 → 1155 | 12 → 14 |

- Horas, viaje y caza son la cuenta del propio `tools/guias.py`, que también cambió; los km y los cruces son de
  `prueba_150_jugador`, que no depende de él: 22 a 26 % menos camino.
- Lo que subió: 1 a 5 cruces de continente por ruta (menos Skyborne de la Alianza) y la caza, 1 a 3 puntos.
- Parte de las misiones de antes no se podían hacer subiendo de nivel (entregas de tela, reputación, campos de batalla,
  nivel 60): unas 32 en la Alianza y 22 en la Horda. `prueba_159b_rutas` revisa que no vuelvan.

## Cómo se lee: humano, 20 a 40 (antes 149 estancias, ahora 53)

Costa Oscura, Espolón y Vallefresno (hasta 20) · Crestagrana · Forjaz y Loch Modan (21) · Los Humedales (22-23) · Ventormenta y
Poniente, los Defias (23) · Crestagrana (23-24) · Espolón y Vallefresno (24-25) · Bosque del Ocaso (25-26) · Los Humedales (26-27) ·
Ocaso (27-28) · Humedales (28) · Arathi (29-30) · Tuercespina (30) · Trabalomas y Alterac (30-31) · Vallefresno (31) · Marjal, Mil Agujas y
Desolace (32-33) · Arathi (34) · Tuercespina (34-35) · Penas y Baldías (35) · Tuercespina (36-37) · Trabalomas, Alterac y Arathi (37) ·
Tuercespina (37-40) · Baldías y Loch Modan (40).

Lo menos bueno: en el 28-29 va y viene entre Ventormenta y Elwynn por la cadena de Stalvan, y en Tuercespina (37-40) son casi 8 horas
seguidas, buena parte cazando.

## Cómo se arma

- `python -I tools/guias.py` usa las rutas guardadas en `tools/guias_rutas.json` (20 s). `--pensar` las piensa otra vez (cerca de
  una hora) y se queda con la mejor. Si los datos ya no dejan una misión, sale sola de la ruta.
- La zona de cada punto (`Z`) sale del mapa (`tools/guias_zonas.py` → `guias_zonas.json`): los 1039 puntos que son meta
  (cazar, hacer, ir) caen en la zona de su `Z`.
- `--revisar` falla con 150 estancias o más, o 30 chicas o más.

## Para otra versión

- 50 a 60: 43 a 50 estancias, la mitad de las chicas; ahí están las cadenas largas.
- La Alianza va al ras: caza 39.9 de 40, 29 chicas de 29, 14 cruces de 14. Un cambio de datos puede pasarla del tope.
- Si llegas un nivel abajo de lo planeado, el motor brinca la misión y vuelve después, a veces cruzando el mar (elfo, 5244 en
  Cuna del Invierno). Faltaría un «llega a nivel N» justo ahí.
- La 174 (tubo de bronce) manda dentro de las Minas de la Muerte: el lugar lo escoge el motor (`MotorPasos`), y hay comerciantes.
