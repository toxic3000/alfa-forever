# 1.5.9 — Equipo 2: memoria y tirones (acotado el 07/12: «la más estable», pocos cambios)

Carpeta: `dist159-memoria`. Datos del juego: `AlfaNucleoDB.medidas` de la copia
`respaldos/WTF-20261207-antes-de-sobrescribir/cuenta/Alfa_Nucleo.lua.bak` (solo lectura).

## De dónde sale lo que vio Toxic

| Sesión | Versión | Carga (ms) | Memoria 30 s → salir | `Alfa` | `Nucleo` | Enciclopedia | `tarea` | c5 / c10 / c50 |
|---|---|---|---|---|---|---|---|---|
| 02/12 20:21 (36 min) | 1.5.7 | 4 022 | 54 → 102 MB | 6,4 → 38,3 | 10,5 → 13,9 | | 13,5 | 121 / 38 / 7 |
| 04/12 11:44 (80 min) | 1.5.8 | 3 868 | 62 → 78 | 10,4 → 6,6 | 13,1 → 24,5 | 4,9 | 19,6 | 414 / 94 / 8 |
| 05/12 14:17 (64 min) | 1.5.8 | 4 212 | 60 → 91 | 9,3 → 17,6 | 12,9 → 24,5 | 5,3 | 49,2 | 256 / 35 / 5 |
| 05/12 15:24 (18 min) | 1.5.8 | 455 | 52 → 102 | 6,8 → 5,6 | 12,5 → **35,7** | **24,3** | **57** | 482 / **252** / 4 |
| 05/12 21:44 (92 min) | 1.5.8 | 4 749 | 59 → 76 | 9,7 → 5,4 | 12,2 → 29,3 | 4,1 | 44,7 | 534 / 43 / 3 |

**Lo que se pudo reproducir sale de lo mismo: usar la Enciclopedia.** En el banco, con su cuenta
(`analisis159_memoria_enciclopedia.lua`): Núcleo 6 → 23 MB, Enciclopedia 12 MB y trozos de fondo de 35 a 54 ms. Que
sea también lo que pasó en SU juego es lo más probable (la sesión de 35,7 MB y 57 ms es la de la Enciclopedia en
24 MB), pero las medidas no guardan qué tenía abierto: se confirma con la próxima sesión.

1. **Núcleo hasta 35 MB:** AlfaDatos sujeta los últimos 3 000 registros que leyó, pesen lo que pesen. Los lugares de
   una criatura común son 141 KB y las fuentes de un objeto, 345: la Enciclopedia llenaba 11 MB y ahí se quedaban.
2. **Trozos de 44-57 ms:** (a) armar los raros y los servicios leía **100 y 120 registros por paso sin mirar el reloj**;
   (b) al terminar una tarea, pintar la lista corría encima de los 8 ms ya gastados; (c) cargar
   `Alfa_Datos_Objetos` (2,8 MB, una vez por sesión): **esto no cambia**, un paquete no se puede cargar por partes.
3. **252 cuadros de más de 10 ms:** abrirla (~55 cuadros seguidos de 8 ms y pico; **no cambia**) y, con la ventana abierta
   mientras llegan nombres, **volver a ordenar los catálogos cada 30 s** (~5 cuadros largos cada vez).
4. **Enciclopedia a 24 MB:** 12 son el catálogo con la ventana en uso (se suelta a los 5 min de cerrarla: en las otras
   sesiones salió en 4-5 MB; **no cambia**); lo demás, basura de ese reordenar.
5. **Picos de 126-259 ms:** en cinco de las siete sesiones el pico ya estaba en los primeros 30 s (`entrada.pk` = `fin.pk`):
   es el entrar al juego, casi seguro bajo la pantalla de carga. Los otros dos (247 el 02/12, 229 el 04/12) pasaron
   jugando y **no sé qué fueron**: las medidas no lo dicen. Candidatos medidos en el banco: abrir por primera vez una
   ventana de Alfa (31-57 ms, ×2,5 en su PC) y `/alfa rendimiento`, que recolecta toda la memoria del juego de golpe
   (100 ms). No toqué ninguno.
6. **Carga de 4 s:** solo en frío (455-480 ms tras un /reload): abrir ~710 archivos (lo midió el equipo 1, en
   `aparcado/1.5.9`). No es de mis archivos.
7. **«recta» en el viaje guardado:** no es una falla de la flecha. Es lo que el plan suponía al salir; en el banco, en ese
   mismo lugar, la flecha va por su camino (1 547 yd) y solo el tramo guardado se queda con lo de antes. Y `velocidad` con
   solo pie y nado cuadra con su nivel (35, sin montura). El arreglo quedó apartado (abajo).

## Qué entra

| Archivo | Cambio |
|---|---|
| `src/Alfa_Nucleo/DatosPropios.lua` (`nuevaCache`) | Los registros se sujetan por peso: 2 MB a lo más (uno de más de 256 KB no se sujeta). El que se va se rearma igual al pedirlo, como antes el 3 001. |
| `src/Alfa_Enciclopedia/Indices.lua` (`pasoRaros`, `pasoServicios`) | Cortan al acabarse el cuadro (una línea cada uno). |
| `src/Alfa_Enciclopedia/Base.lua` (`tick`) | Si el cuadro ya gastó 3 ms, lo que espera a la tarea (pintar la lista) corre solo en el cuadro que sigue. |
| `src/Alfa_Enciclopedia/Nombres.lua` | `ORDENAR_CADA` 30 → 120 s (y el comentario que lo decía en `Ventana.lua`). |

Nada de navegación, ajustes, textos, datos guardados ni migraciones.

**Lo que puede notarse distinto:** con la Enciclopedia abierta, un objeto cuyo nombre acaba de llegar tarda hasta 2 min (antes
30 s) en acomodarse en su lugar de la lista; buscarlo lo encuentra igual al momento.

## Antes y después

Misma escena, misma cuenta (copia de la de Toxic), una corrida tras otra: HEAD (1.5.8) y el código final. Los MB se repiten
iguales; los ms, no (la PC estaba al 65 % por otros equipos, y la de Toxic va ~2,5 veces más lenta que el banco).

| Banco | 1.5.8 | Ahora |
|---|---|---|
| Núcleo al entrar | 6,2 MB | 6,2 MB |
| Núcleo con la Enciclopedia abierta 1 min | 16,3 | 12,1 |
| Núcleo tras ver 60 objetos y 60 PNJ | **22,9** | **13,8** |
| Memoria viva total en ese momento | 83,7 | 72,8 |
| Abierta 5 min más: Núcleo / Enciclopedia | 20,6 / 12,1 | 13,9 / 12,1 |
| Cerrada 6,5 min: Núcleo / Enciclopedia | 11,7 / 2,5 | 11,7 / 2,5 (igual) |
| Trozo de fondo más largo al abrirla | **39 ms** | **16 ms** |
| Trozo más largo viendo fichas | 22 ms | 13 ms |
| Con la ventana abierta 5 min: trozos de más de 10 ms | 18 de 26 (máx 17 ms) | 0 de 9 (máx 9), más 6 avisos en su propio cuadro (máx 11 ms) |
| Cuadros de más de 8 ms al abrirla | 59 | 62 (**igual**: no mejora) |
| Basura por minuto con la ventana abierta | 4,3 MB | 2,3 MB |

**La lista no tarda más en salir** dentro de lo que se puede medir: `prueba_156_datos` (tope 45 cuadros) dio 41-73 con HEAD y
32-60 con esto, según la carga de la PC; sola y con la PC tranquila, pasa.

## Pruebas

- `tools/banco/prueba_159_memoria.lua` (6 pasos, ~13 s). Con HEAD **falla** en cuatro (`falla_antes.py`: «sí falla con HEAD»):
  la memoria del Núcleo, los raros y servicios, el aviso aparte y el reordenar. Con esto, 0 errores: Núcleo +4,4 MB (tope 8,5;
  HEAD +9,7), 8 registros en el peor cuadro (HEAD 120), 3 reordenadas en 5 min (HEAD 10).
- Además comprueba lo que podía romperse: un registro que se soltó se rearma idéntico, un nombre recién llegado se encuentra al
  buscarlo aunque la lista no se haya reordenado, una tarea que truena avisa igual, y el ratón sigue libre.
- `prueba.py` completo con `dist159-memoria`: `RESULTADO: con problemas`, **ninguno de estos cambios**. La lista, abajo.

## Apartado (no entra; con su riesgo)

`docs/notas-1.5.9/memoria/aparcado.patch` (más `aparcado_prueba.lua` y `aparcado_textos/`). Para usarlo:
`git apply --exclude=src/Alfa_Nucleo/DatosPropios.lua` (esa parte ya entró, mejorada).

| Qué | Qué daría | Riesgo |
|---|---|---|
| Puertas de Senderos compactas (`Puertas.lua`, `Buscador.lua`) | 23 → 6,7 KB por pedazo; basura al caminar ~6 → ~2,5 MB/min | **Alto:** toca al lector de todos los caminos. En la sesión larga del banco los caminos salieron del mismo largo, pero nadie lo ha jugado. |
| El tramo guarda lo medido (`Seguir.lua`, `Ruta.lua`): el «recta» del viaje guardado | El tiempo del plan coincide con el de la flecha | **Medio:** cambia con qué cuenta el plan. |
| Basura chica (`Cliente.lua`, `Aprende.lua`, `Alfa_Mundo`) | Con el mapa abierto, de 20 a 10 preguntas de posición por segundo | Bajo, pero se nota poco. |
| **Medidas:** memoria de cada módulo a lo largo de la sesión y qué causó cada tirón, en `/alfa rendimiento` | La próxima sesión **diría sola** qué fue un pico | Bajo-medio: vigila cada cuadro y son textos nuevos en 10 idiomas. |

## Para el coordinador

1. **No entregué una parte del encargo original:** `/alfa rendimiento` con la memoria a lo largo de la sesión (la última fila
   de arriba). Lo aparté por «nada nuevo». El costo: si en la próxima sesión hay otro pico de 200 ms, **otra vez no sabremos
   de qué fue**. Es lo único apartado que yo pondría a tu consideración.
2. **Los picos de 126-259 ms no están arreglados.** Cinco de siete son de entrar al juego; de los otros dos no sé la causa.
3. **Lo que se arregló es con la Enciclopedia.** Si Toxic casi no la abre, notará poco.
4. Toqué cuatro archivos de `src/Alfa_Enciclopedia/` (eran del equipo 1, ya detenido). `Pagina.lua` no es mío.
5. Lo que falla en `prueba.py` y no es de aquí (no toqué nada de `motor/`):
   - `prueba_145_ux`, `prueba_156_ruido` y NOTAS DE VERSIÓN: faltan las notas de la 1.5.9 (`Novedades.lua`, `LoNuevo.lua`).
   - **`prueba_159_recorrido` y `prueba_158_desvio` (equipo 5): son de la flecha y vale la pena verlas.** Siguiendo la flecha, el
     humano no llega a entregar la misión 332 (paso 40; se queda a 20 yd) ni el orco la 784 (paso 36; se queda a 656 yd), y apunta
     hacia atrás. La navegación es la de HEAD: si la prueba está bien, **eso ya está en la 1.5.8**.
   - `prueba_149_viaje`, `prueba_150_carga_entrada`, `prueba_156_datos`: de tiempo; corridas solas, las tres pasan.
   - VISUAL: `pagina-inicio`, `pagina-lya` y `ventana-reporte` cambiaron; y `docs/MAPA.md` está atrasado (`tools/mapa.py`).

## Qué revisar en el juego (cuando se instale)

1. Abrir la Enciclopedia, buscar algo, ver unas 20 fichas y dejarla abierta 5 minutos: sin tirones mientras está abierta. Al
   abrirla por primera vez sí puede sentirse un jalón corto: eso no cambió.
2. Salir del juego normal (no a la fuerza): ahí se guardan las medidas. Lo esperado en esa sesión: el Núcleo bastante abajo de
   los 24-35 MB de antes (en el banco, 14) y la tarea más larga bastante abajo de 44-57 ms.
3. Las listas de raros y de servicios (posaderos, instructores…) salen completas, como antes.

## CHANGELOG

**Español**
- La Enciclopedia se siente más suave: prepara sus listas de a poquito y ya no da jalones mientras lees.
- Ver muchas fichas en la Enciclopedia ya no infla la memoria de Alfa: usa alrededor de 10 MB menos.

**English**
- The Encyclopedia feels smoother: it prepares its lists little by little and no longer hitches while you read.
- Browsing lots of Encyclopedia pages no longer bloats Alfa's memory: it uses around 10 MB less.
