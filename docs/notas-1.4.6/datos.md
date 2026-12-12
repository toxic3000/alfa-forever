# Datos propios contra Polestar (1.4.6)

Lo escribe `python -I tools/datos.py`; no se edita a mano.

## De dónde salió cada cosa

| Datos | De VMaNGOS | Añadidos de CMaNGOS |
|---|---|---|
| misiones | 4433 | 0 |
| pnj | 7665 | 87 |
| objetos_mundo | 7942 | 200 |
| objetos | 9819 | 53 |
| pnj_fiesta | 151 | 2 |
| pnj_info | 7665 | 87 |
| obj_fiesta | 271 | 30 |
| vende | 956 | 5 |
| objetos_info | 2095 | 15 |
| encuentros | 0 | 240 |
| botin | 250 | 3 |

Paquete (`src/Alfa_Datos/`, viaja con Alfa y se carga al pedirlo): Botin.lua 36 KB, Contenido.lua 35 KB, Historia.lua 2 KB, Indices.lua 172 KB, Mazmorras.lua 88 KB, Metas.lua 16 KB, Misiones.lua 299 KB, Objetos.lua 458 KB, ObjetosMundo.lua 778 KB, Pnj.lua 891 KB.

Del mundo al mapa con tools/mapas.json (medidos por Alfa en el juego, con la zona de cada punto).

## Radios de los grupos (1.4.9, C20)

| Grupos | ≤ 30 yd | ≤ 60 yd | ≤ 120 yd | ≤ 240 yd | más de 240 yd |
|---|---:|---:|---:|---:|---:|
| pnj | 30142 | 5957 | 136 | 0 | 0 |
| objetos_mundo | 36782 | 1767 | 33 | 0 | 0 |

## VMaNGOS contra CMaNGOS

Antes de juntarlas: lo que trae cada base y cuánto coinciden. Manda VMaNGOS (con su `patch` de la 1.12); de CMaNGOS solo entra lo que VMaNGOS no tiene.

| Datos | VMaNGOS | CMaNGOS | En las dos | Solo VMaNGOS | Solo CMaNGOS |
|---|---|---|---|---|---|
| misiones | 4433 | 4245 | 4245 | 188 | 0 |
| pnj | 7665 | 7541 | 7454 | 211 | 87 |
| objetos_mundo | 7942 | 7897 | 7697 | 245 | 200 |
| objetos | 9819 | 9739 | 9686 | 133 | 53 |
| botin | 250 | 253 | 250 | 0 | 3 |
| pnj_info | 7665 | 7541 | 7454 | 211 | 87 |
| vende | 956 | 915 | 910 | 46 | 5 |
| objetos_info | 2095 | 2056 | 2041 | 54 | 15 |

| Dato de misión | Igual | Distinto |
|---|---|---|
| nivel | 4184 (98.6 %) | 61 |
| nivel mínimo | 4057 (95.6 %) | 188 |
| razas | 1948 (45.9 %) | 2297 |
| quién la da | 4058 (95.6 %) | 187 |
| quién la recibe | 4112 (96.9 %) | 133 |
| objetivos | 4200 (98.9 %) | 45 |
| antes | 4053 (95.5 %) | 192 |
| una de | 4215 (99.3 %) | 30 |
| en el diario | 4225 (99.5 %) | 20 |

Ejemplos de «quién la da» distinto (misión: VMaNGOS → CMaNGOS):
- 415: [1378, 1872] → [1872]
- 510: [-1740, -1739, -1738] → [-186420, -1740]
- 511: [-1740, -1739, -1738] → [-186420, -1740]
- 934: [3515] → []
- 1097: [415, 514] → [514]

Ejemplos de «objetivos» distinto (misión: VMaNGOS → CMaNGOS):
- 216: [1, 3925, 12, 1, 3924, 12] → [1, 3925, 8, 1, 3924, 8]
- 275: [1, 1040, 12] → [1, 1040, 8]
- 303: [1, 1051, 15, 1, 1053, 5, 1, 1052, 5, 1, 1054, 5] → [1, 1051, 10, 1, 1053, 5, 1, 1052, 5, 1, 1054, 5]
- 504: [1, 2287, 15] → [1, 2287, 10]
- 518: [1, 2254, 14] → [1, 2254, 10]

Ejemplos de «antes» distinto (misión: VMaNGOS → CMaNGOS):
- 6: [18, 33] → [18]
- 122: [118] → [119]
- 124: [118] → [119]
- 206: [205] → [202, 205]
- 207: [] → [203, 204]

Lugares de PNJ (hasta 4000 en las dos): de cada grupo de VMaNGOS al de CMaNGOS más cercano, mediana 0 yd, 90 % por debajo de 29 yd (21983 grupos).

## Misiones

- Polestar: 5410 · nuestras: 4434 · en las dos: 4433 · solo en Polestar: 977 · solo nuestras: 1

| Dato | Igual | Distinto |
|---|---|---|
| nivel | 4403 (99.3 %) | 30 |
| nivel mínimo | 4400 (99.3 %) | 33 |
| razas | 4411 (99.5 %) | 22 |
| quién la da | 4338 (97.9 %) | 95 |
| quién la recibe | 4366 (98.5 %) | 67 |
| objetivos | 4344 (98.0 %) | 89 |
| antes | 4067 (91.7 %) | 366 |

Razas: donde el servidor dice «cualquiera» (0) y Polestar pone la facción del que la da, cuenta como igual; la facción se sacará del PNJ en la fase 3.

Solo en Polestar: 971 con id ≥ 30000 (contenido propio de WoW Forever) y 6 de antes.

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
- 6 Bounty on Garrick Padfoot: [18] → [18, 33]
- 11 Riverpaw Gnoll Bounty: [76] → []
- 19 Tharil'zun: [20, 98387] → [20]
- 33 Wolves Across the Border: [] → [5261]
- 46 Bounty on Murlocs: [39] → []
- 115 Shadow Magic: [20, 98387] → [20]
- 122 Underbelly Scales: [119] → [118]
- 124 A Baying of Gnolls: [119] → [118]

## PNJ

- Polestar: 5199 · en las dos: 4457 · solo en Polestar: 742 (de ellos con id ≥ 200000: 452)
- Con lugar en Polestar: 3891; los mismos mapas (o más): 3082 (79.2 %)
- Distancia de cada punto de Polestar al grupo nuestro más cercano: mediana 4 yd, 90 % por debajo de 36 yd (17061 puntos)

## Objetos del mundo

- Polestar: 1039 · en las dos: 814 · solo en Polestar: 225 (de ellos con id ≥ 200000: 188)
- Con lugar en Polestar: 724; los mismos mapas (o más): 563 (77.8 %)
- Distancia de cada punto de Polestar al grupo nuestro más cercano: mediana 5 yd, 90 % por debajo de 203 yd (15765 puntos)

## Objetos (botín y comerciantes)

- Polestar: 2783 · en las dos: 1657 · solo en Polestar: 1126
- Los mismos PNJ que lo sueltan: 1251 (75.5 %); los nuestros incluyen todos los de Polestar: 1508 (91.0 %)

