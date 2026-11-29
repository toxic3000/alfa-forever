# Nodos propios contra la base vieja (1.4.7)

Lo escribe `python -I tools/nodos.py`; no se edita a mano.

Base nueva: `src/Alfa_Recoleccion/BaseAlfa.lua`, 89 ids, 28522 puntos, 61 recursos en la lista de Alfa. Del mundo al mapa con los marcos de mapa de Polestar (provisional, hasta medirlos con /alfa mapas); 691 puntos quedaron fuera de todo mapa conocido (mazmorras o zonas sin marco).

| Base | Ids (con variantes) | Puntos | Añadidos | En grupo «uno de estos» | De id 0 (spawn_entry) |
|---|---:|---:|---:|---:|---:|
| VMaNGOS | 104 | 20785 | 20785 | 20586 | 0 |
| CMaNGOS | 101 | 18434 | 8444 | 17636 | 164 |

## Cobertura de la base vieja (GatherLite)

- Puntos de la base vieja: 34881 (más 0 de ids que el catálogo no conoce); 2590 en zonas sin marco conocido (no se pueden medir: cuentan como no cubiertos).
- Cubiertos por la nueva (el mismo recurso a <= 40 yd en el mundo): **26313 (75.4 %)**. Meta para dejar la vieja: 95 %.
- De esos, en la misma zona del mapa: 20111 (57.7 %). La diferencia son puntos que la nueva puso en la zona vecina (se arregla con la rejilla de `/alfa mapas`).

| Tipo | Puntos viejos | Cubiertos |
|---|---:|---:|
| hierbas | 17151 | 12444 (72.6 %) |
| mineria | 13391 | 11175 (83.5 %) |
| pesca | 689 | 257 (37.3 %) |
| tesoros | 3650 | 2437 (66.8 %) |

Zonas (uiMapID) de menos a más cubiertas:

| Zona | Puntos viejos | Cubiertos |
|---|---:|---:|
| 1453 | 29 | 0 (0.0 %) |
| 1454 | 21 | 0 (0.0 %) |
| 1455 | 15 | 0 (0.0 %) |
| 2482 | 308 | 0 (0.0 %) |
| 2521 | 1458 | 0 (0.0 %) |
| 2548 | 682 | 0 (0.0 %) |
| 2652 | 142 | 0 (0.0 %) |
| 1448 | 500 | 57 (11.4 %) |
| 1412 | 1411 | 514 (36.4 %) |
| 1438 | 797 | 418 (52.4 %) |
| 1433 | 1399 | 925 (66.1 %) |
| 1429 | 937 | 628 (67.0 %) |
| 1420 | 942 | 635 (67.4 %) |
| 1411 | 890 | 609 (68.4 %) |
| 1426 | 828 | 582 (70.3 %) |
| 1456 | 17 | 12 (70.6 %) |
| 1413 | 1652 | 1193 (72.2 %) |
| 1440 | 1073 | 884 (82.4 %) |
| 1451 | 573 | 477 (83.2 %) |
| 1439 | 793 | 663 (83.6 %) |
| 1444 | 739 | 622 (84.2 %) |
| 1437 | 1205 | 1016 (84.3 %) |
| 1447 | 859 | 734 (85.4 %) |
| 1445 | 597 | 519 (86.9 %) |
| 1431 | 801 | 701 (87.5 %) |
| 1424 | 1069 | 938 (87.7 %) |
| 1443 | 854 | 753 (88.2 %) |
| 1436 | 937 | 827 (88.3 %) |
| 1425 | 812 | 738 (90.9 %) |
| 1452 | 609 | 554 (91.0 %) |
| 1423 | 755 | 691 (91.5 %) |
| 1416 | 742 | 682 (91.9 %) |
| 1446 | 644 | 594 (92.2 %) |
| 1434 | 1389 | 1284 (92.4 %) |
| 1417 | 1045 | 980 (93.8 %) |
| 1422 | 457 | 429 (93.9 %) |
| 1421 | 874 | 829 (94.9 %) |
| 1432 | 877 | 832 (94.9 %) |
| 1435 | 717 | 685 (95.5 %) |
| 1419 | 293 | 280 (95.6 %) |
| 1441 | 750 | 717 (95.6 %) |
| 1442 | 895 | 862 (96.3 %) |
| 1428 | 586 | 568 (96.9 %) |
| 1418 | 699 | 681 (97.4 %) |
| 1449 | 643 | 637 (99.1 %) |
| 1427 | 566 | 563 (99.5 %) |

Lo que más falta (recurso en zona, con 20 o más puntos sin cubrir):

| Recurso | Zona | Puntos viejos | Sin cubrir |
|---|---|---:|---:|
| copper_vein | 2521 | 443 | 443 |
| peacebloom | 2521 | 392 | 392 |
| silverleaf | 2521 | 348 | 348 |
| silverleaf | 1412 | 399 | 269 |
| copper_vein | 1412 | 429 | 267 |
| peacebloom | 1412 | 334 | 224 |
| earthroot | 2521 | 165 | 165 |
| iron_deposit | 2548 | 158 | 158 |
| silverleaf | 1438 | 259 | 127 |
| peacebloom | 1438 | 242 | 123 |
| silverleaf | 1429 | 275 | 118 |
| peacebloom | 1429 | 210 | 109 |
| copper_vein | 1433 | 263 | 105 |
| mageroyal | 1413 | 199 | 104 |
| copper_vein | 1411 | 292 | 104 |
| silverleaf | 1420 | 278 | 101 |
| briarthorn | 1413 | 194 | 100 |
| peacebloom | 1420 | 223 | 97 |
| silverleaf | 1426 | 222 | 94 |
| heavy_thorium_vein | 2482 | 92 | 92 |
| peacebloom | 1411 | 210 | 85 |
| large_chunk_of_amber | 1438 | 84 | 84 |
| silverleaf | 1411 | 190 | 82 |
| truesilver_deposit | 1448 | 81 | 80 |
| peacebloom | 1426 | 188 | 80 |
| battered_chest | 1412 | 126 | 76 |
| copper_vein | 1429 | 297 | 75 |
| copper_vein | 1420 | 284 | 75 |
| mageroyal | 2521 | 72 | 72 |
| copper_vein | 1426 | 285 | 71 |
| battered_chest | 1433 | 117 | 70 |
| tin_vein | 1433 | 226 | 69 |
| solid_chest | 2548 | 65 | 65 |
| plaguebloom | 1448 | 64 | 64 |
| bruiseweed | 1413 | 102 | 63 |
| stranglekelp | 2548 | 62 | 62 |
| giant_clam | 1437 | 62 | 62 |
| earthroot | 1412 | 123 | 61 |
| gromsblood | 1448 | 60 | 57 |
| solid_chest | 1431 | 95 | 55 |

Avisos de la lista:

- CMaNGOS: 179495 (mossy_footlocker) no está en la base
