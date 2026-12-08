# 1.5.9, segunda vuelta: planes (hecho)

Pedido de Toxic: «no quites lo de los planes, es importante ese apartado, solo mejóralo con datos más precisos».

## Para el jugador

- **Planes** vuelve al menú, después de Misiones (siete nombres). Misiones se queda con Mis misiones, Mazmorras y «Elegir otra guía».
- La página, de arriba abajo: «¿Qué quieres conseguir?» (escribes y arma el plan), tus planes (el que sigues primero: meta de ahora, cuánto llevas, dónde y a cuánto), plantillas de tu nivel (la que ya sigues no se ofrece otra vez), las guías que sigues y tus misiones. En Misiones ya no se repite nada de esto.

## Los datos

Una sola respuesta para el texto, el tiempo y la flecha: `src/Alfa_Rutas/Maneras.lua` (`M.Maneras.De(item, cuantos)`): comprar, botín, nodos, cuero, pesca, subasta, misión o «no sé». Forjas y yunques: `ForjasDatos.lua` (`tools/forjas.py`, de VMaNGOS).

| Meta | Antes | Ahora |
|---|---|---|
| 8590 (el plan de Toxic) | «Lo venden los comerciantes, 10 de oro» | «No sé de dónde sale», sin flecha falsa |
| 40 barras de cobre | 40 nodos, 1 h 16 min; meta suelta sin flecha | 14 nodos, ≈ 15–20 min; lleva a las menas |
| Fundir | un instructor en Forjaz | la forja más cercana (Costasur 51.2, 57.1) |
| «Cómo hacerlo» | error de Lua | arreglado |
| Cuero, hierbas, pociones sin el oficio | cadenas imposibles, hasta 9 h | la subasta, y dice por qué |
| Tela y botín | «humanoides de nivel 25 a 40», flecha a otro lado | nivel, %, zona, peleas y tiempo; la flecha va ahí |
| Cocina o Pesca a 300 | un entrenador | la misión de Artesano (Tanaris, Marjal) |
| Equitación | sin flecha | su entrenador (Elwynn, 84.3, 64.9) |
| 100 de oro | «2 072 380 por hora» | vender primero; cazar cerca, 2 a 5 de oro por hora |
| Lo del banco | no contaba | cuenta |
| Plantillas | cuatro, iguales para todos | desde donde vas (Minería 122 a 150, Monasterio a 11 min) |

## Pruebas

`prueba_159b_planes.lua` (Toxic), `_horda.lua` (orco 22) y `_pagina.lua` (menú y página): 0 errores; con el código de antes, 32, 8 y 5.
`analisis159b_planes.lua` imprime qué dice cada meta; `galeria159b_planes.lua` saca las capturas.

## Sin comprobar en el juego

- Nodos por veta (2 a 4 menas), segundos por pelea (25) y oro por hora son cálculos.
- Dónde se pesca cada pez: el banco no tiene los nombres de esas zonas.
