# Datos propios contra Polestar (1.4.6)

Lo escribe `python -I tools/datos.py`; no se edita a mano.

## De dónde salió cada cosa

| Datos | De VMaNGOS | Añadidos de CMaNGOS |
|---|---|---|
| misiones | 4433 | 0 |
| pnj | 7665 | 85 |
| objetos_mundo | 7942 | 195 |
| objetos | 9819 | 53 |
| encuentros | 0 | 240 |
| botin | 250 | 3 |

Paquete (`src/Alfa_Datos/`, viaja con Alfa y se carga al pedirlo): Botin.lua 36 KB, Misiones.lua 217 KB, Objetos.lua 305 KB, ObjetosMundo.lua 658 KB, Pnj.lua 583 KB.

Del mundo al mapa con el archivo de mapas de Polestar (provisional, hasta medirlos con /alfa mapas).

## Misiones

- Polestar: 5410 · nuestras: 4433 · en las dos: 4432 · solo en Polestar: 978 · solo nuestras: 1

| Dato | Igual | Distinto |
|---|---|---|
| nivel | 4402 (99.3 %) | 30 |
| nivel mínimo | 4399 (99.3 %) | 33 |
| razas | 4410 (99.5 %) | 22 |
| quién la da | 4332 (97.7 %) | 100 |
| quién la recibe | 4359 (98.4 %) | 73 |
| objetivos | 4343 (98.0 %) | 89 |
| antes | 4084 (92.1 %) | 348 |

Razas: donde el servidor dice «cualquiera» (0) y Polestar pone la facción del que la da, cuenta como igual; la facción se sacará del PNJ en la fase 3.

Solo en Polestar: 972 con id ≥ 30000 (contenido propio de WoW Forever) y 6 de antes.

Ejemplos de «quién la da» distinto (id, misión, Polestar → nuestra):
- 236 Awaiting Word: [888] → []
- 311 Return to Marleth: [-270, -269] → [-270]
- 474 Defeat Nek'rosh: [-630696, -1609] → [-1609]
- 489 Seek Redemption!: [2081, 2083, 2151] → [2083]
- 490 Bounty: Gnarlpine Furbolg: [2155] → []
- 549 WANTED: Syndicate Personnel: [-556670, -1763] → [-1763]
- 567 Dangerous!: [-556669, -2008] → [-2008]
- 614 The Captain's Chest: [2500] → []

Ejemplos de «objetivos» distinto (id, misión, Polestar → nuestra):
- 90 Seasoned Wolf Kabobs: [(2, 1015)] → [(2, 1015), (2, 2665)]
- 172 Children's Week: [(2, 1923)] → []
- 273 Resupplying the Excavation: [(1, 15885)] → []
- 452 Pyrewood Ambush: [(1, 2060)] → []
- 590 A Rogue's Deal: [(1, 6784)] → []
- 934 Crown of the Earth: [(2, 5646)] → []
- 974 Finding the Source: [] → [(1, 10541)]
- 1045 Raene's Cleansing: [(1, 3932), (2, 5388)] → [(1, 3696), (1, 3932)]

Ejemplos de «antes» distinto (id, misión, Polestar → nuestra):
- 11 Riverpaw Gnoll Bounty: [76] → []
- 19 Tharil'zun: [20, 98387] → [20]
- 33 Wolves Across the Border: [] → [5261]
- 46 Bounty on Murlocs: [39] → []
- 115 Shadow Magic: [20, 98387] → [20]
- 122 Underbelly Scales: [119] → [118]
- 124 A Baying of Gnolls: [119] → [118]
- 206 Mai'Zoth: [202, 205] → [205]

## PNJ

- Polestar: 5199 · en las dos: 4449 · solo en Polestar: 750 (de ellos con id ≥ 200000: 457)
- Con lugar en Polestar: 3883; los mismos mapas (o más): 2743 (70.6 %)
- Distancia de cada punto de Polestar al grupo nuestro más cercano: mediana 17 yd, 90 % por debajo de 410 yd (15618 puntos)

## Objetos del mundo

- Polestar: 1039 · en las dos: 812 · solo en Polestar: 227 (de ellos con id ≥ 200000: 189)
- Con lugar en Polestar: 723; los mismos mapas (o más): 461 (63.8 %)
- Distancia de cada punto de Polestar al grupo nuestro más cercano: mediana 32 yd, 90 % por debajo de 593 yd (15598 puntos)

## Objetos (botín y comerciantes)

- Polestar: 2783 · en las dos: 1657 · solo en Polestar: 1126
- Los mismos PNJ que lo sueltan: 1251 (75.5 %); los nuestros incluyen todos los de Polestar: 1508 (91.0 %)

