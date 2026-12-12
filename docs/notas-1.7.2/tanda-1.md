# 1.7.2, tanda 1 — Que responda al momento (12/12/2026)

Once puntos de `docs/PLAN-1.7.2.md`. Todo lo de aquí está medido en el banco; falta lo que diga el juego (abajo).

| # | Qué | Base (1.7.1) | Ahora | Prueba |
|---|---|---|---|---|
| 1 | Guías de Cocina, Encantamiento, Herboristería y Pesca | 50–80 ms en el clic | 0 ms en el clic; abren en un cuarto de segundo | `prueba_172_*` de oficios |
| 2 | Cambiar de estilo | 426–688 ms de un jalón | lo que se ve primero, lo demás en el fondo | `prueba_172_*` de estilo |
| 3 | «Empezar» con misiones cerca | 1,3–2,0 s | 0,25–0,53 s, y se acomoda sola al acabar de medir | `analisis172_cerca.lua` |
| 4 y 11 | Las 31 páginas | 5 con cuadros de 25 ms o más (hasta 46) | ninguna; el más largo, 11 ms | `prueba_172_paginas.lua` |
| 5 | El fondo de «¿Qué quieres hacer?» | 18 ms en el juego | suelta el cuadro si otro trozo como el último no cabe | `N.Tarea` |
| 6 | Datos de misiones y viajes | un cuadro de ~56 ms a los 5 s de entrar | bajo la pantalla de carga, callados | `prueba_172_datos.lua` |
| 7 | Memoria del Núcleo | 24 778 piezas al buscar por primera vez | 1 183 | `prueba_172_buscador.lua` |
| 8 y 10 | Relojes del mapa y la entrada | 182 de 201 relojes en 35 s; 80 casillas de un jalón | un reloj por trabajo; casillas de 2 en 2 | `prueba_172_relojes/casillas.lua` |
| 9 | Archivo guardado (con una copia de la cuenta real) | 889 KB | 607 KB en la cuenta del banco (cerca de 580 en disco) | `prueba_172_guardado.lua` |

## Cómo funciona

- **Páginas por partes:** `motor/Alfa/Base/Pedazos.lua` (`N.EnPedazos`, `N.Respiro(pieza)`, `N.Llenando`, `N.EnTrabajo`). Una
  página a medio armar lleva `view.alfaArmando`; si un suceso del juego quiere repintarla, se apunta (`alfaOtraVez`) y se hace al
  terminar. Sin eso salían botones y tarjetas dobles.
- **El buscador no arma páginas:** la primera búsqueda armaba todas las páginas ocultas (~8 MB que el juego no deja soltar).
  Ahora lee `motor/Alfa/UI/IndiceFilas.lua`, que escribe `tools/indice_ajustes.py`. **Al agregar o cambiar un ajuste de una
  página propia, hay que volver a correrlo** (`--revisar` y `prueba_172_buscador` fallan si está atrasado).
- **Lo guardado:** la copia de lo valioso ya no repite las historias de Lya (vivían dos veces en el mismo archivo); cada receta
  es un texto en el archivo y una tabla mientras juegas (`M.Catalogo()` abre, `M.CerrarCatalogo()` cierra al salir); la rejilla
  de `/alfa mapas` se va a los 7 días (`tools/mapas.py` se niega a escribir sin ella). Con la 1.7.1 un recetario en texto se
  ignora y se vuelve a leer al abrir el oficio: se puede volver atrás.
- **`N.PorPedazos(fn)`**: un solo temporizador para todo un trabajo. Se quita solo al acabar (`prueba_129_optim` lo vigila).

## Lo que falta que diga el juego

1. Abrir Alfa y pasar por Inicio, Mis misiones, Mazmorras, Oficios y Bolsas: ¿alguna da un tirón?
2. Cambiar de estilo en Ajustes › Apariencia.
3. Escribir algo en el buscador de Alfa.
4. «¿Qué quieres hacer?» con Misiones cerca.
5. La guía de Cocina o la de Pesca.
6. Al terminar, `/alfa rendimiento`: el tirón más largo (meta: menos de 33 ms) y la memoria del Núcleo (meta: no más de +4 MB).
