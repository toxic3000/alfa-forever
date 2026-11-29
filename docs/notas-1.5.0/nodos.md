# Nodos propios de Recolección (1.5.0)

Lo escribe `python -I tools/nodos.py`; no se edita a mano.

Base: `src/Alfa_Recoleccion_Nodos/BaseAlfa.lua` (a pedido) con su índice `src/Alfa_Recoleccion/BaseIndice.lua`: 109 ids, 29813 puntos, 61 recursos en la lista de Alfa. Del mundo al mapa con los marcos de mapa que trae tools/datos.py (provisional, hasta medirlos con /alfa mapas); 757 puntos quedaron fuera de todo mapa conocido (mazmorras o zonas sin marco).

| Base | Ids (con variantes) | Puntos | Añadidos | En grupo «uno de estos» | De id 0 (spawn_entry) | De id 0 (grupos) |
|---|---:|---:|---:|---:|---:|---:|
| VMaNGOS | 132 | 22350 | 22291 | 22150 | 0 | 0 |
| CMaNGOS | 130 | 22931 | 8281 | 19936 | 164 | 1962 |

Lo que un nodo común trae de un raro (C56): gold_vein en iron_deposit 13 %, silver_vein en copper_vein 3 %, silver_vein en tin_vein 18 %, truesilver_deposit en mithril_deposit 7 %.

## Cobertura de la base vieja (GatherLite, hasta la 1.4.9)

- Puntos de la base vieja: 34881 (más 0 de ids que su catálogo no conoce).
- Cubiertos por la nueva (el mismo recurso a <= 40 yd en el mundo): **27286 (78.2 %)**.
- Sin contar lo que no se puede medir (2420 en zonas sin marco conocido) ni los recursos que solo tiene Forever (621: no están en las bases; Alfa los aprende al recolectarlos): **27286 de 31840 (85.7 %)**.

| Tipo | Puntos viejos | Cubiertos |
|---|---:|---:|
| hierbas | 17151 | 13000 (75.8 %) |
| mineria | 13391 | 11387 (85.0 %) |
| pesca | 689 | 462 (67.1 %) |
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
| 1412 | 1411 | 514 (36.4 %) |
| 1438 | 797 | 418 (52.4 %) |
| 1433 | 1399 | 925 (66.1 %) |
| 1429 | 937 | 628 (67.0 %) |
| 1420 | 942 | 635 (67.4 %) |
| 1411 | 890 | 609 (68.4 %) |
| 1426 | 828 | 582 (70.3 %) |
| 1456 | 17 | 12 (70.6 %) |
| 1451 | 573 | 477 (83.2 %) |
| 1440 | 1073 | 902 (84.1 %) |
| 1444 | 739 | 622 (84.2 %) |
| 1447 | 859 | 734 (85.4 %) |
| 1445 | 597 | 519 (86.9 %) |
| 1431 | 801 | 701 (87.5 %) |
| 1439 | 793 | 694 (87.5 %) |
| 1443 | 854 | 753 (88.2 %) |
| 1437 | 1205 | 1064 (88.3 %) |
| 1436 | 937 | 838 (89.4 %) |
| 1425 | 812 | 738 (90.9 %) |
| 1452 | 609 | 554 (91.0 %) |
| 1423 | 755 | 691 (91.5 %) |
| 1416 | 742 | 682 (91.9 %) |
| 1446 | 644 | 594 (92.2 %) |
| 1434 | 1389 | 1285 (92.5 %) |
| 1424 | 1069 | 1001 (93.6 %) |
| 1417 | 1045 | 980 (93.8 %) |
| 1422 | 457 | 429 (93.9 %) |
| 1413 | 1652 | 1553 (94.0 %) |
| 1432 | 877 | 832 (94.9 %) |
| 1435 | 717 | 685 (95.5 %) |
| 1419 | 293 | 280 (95.6 %) |
| 1441 | 750 | 717 (95.6 %) |
| 1448 | 500 | 478 (95.6 %) |
| 1442 | 895 | 864 (96.5 %) |
| 1421 | 874 | 847 (96.9 %) |
| 1428 | 586 | 568 (96.9 %) |
| 1418 | 699 | 681 (97.4 %) |
| 1449 | 643 | 637 (99.1 %) |
| 1427 | 566 | 563 (99.5 %) |

Avisos de la lista:

- CMaNGOS: 179495 (mossy_footlocker) no está en la base
