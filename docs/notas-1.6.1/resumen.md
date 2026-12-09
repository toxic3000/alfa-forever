# 1.6.1 — notas de trabajo (09/12/2026)

Plan y método: `docs/PLAN-1.6.1.md` (mapa mental + los cinco modelos del AI-Leadership + KPI con línea base).

## Datos del juego real (todo H)
Leídos del WTF de Toxic (solo lectura) con `lupa`: `AlfaNucleoDB.medidas` (10 sesiones, 05/12–09/12),
`AlfaNucleoDB.errores` (6 errores, todos de la 1.3.7–1.3.9, ninguno nuevo; 0 bloqueos), `AlfaNucleoDB.bienvenida.usados`
(10 claves, ninguna de Planes) y `AlfaDB.alfaViaje.vuelos` (51 vuelos medidos al aterrizar).

- Vuelos: error mediano 0,4 % contra `Ruta.lua` (30 yd/s + 2 s por escala). Directos: 29,8–30,2 yd/s. No se toca.
- Trabajo de fondo (`tarea`): 41–114 ms en un cuadro (tope 8). Picos (`pk`): 121–579 ms. Sin causa guardada.

## Lo que entró
| # | Qué | Archivos | Prueba (falla con la 1.6.0) |
|---|---|---|---|
| 1 | Los tirones con su causa, el pedazo de fondo más largo con su archivo, la memoria a lo largo de la sesión y lo que tarda cada paquete a pedido (lo aparcado de la 1.5.9, sin bajar el tope de 8 ms) | `motor/Alfa/Base/Eventos.lua` (`B.AlLento`), `src/Alfa_Nucleo/Medidas.lua`, `src/Alfa_Nucleo/Reloj.lua` (`N.Tarea.Carga`, `peor/quien/cargas`), `motor/Alfa/Viaje/Senderos.lua` y `Puertas.lua` (sus cargas ya no cuentan como pedazo), `DatosPropios.lua` (`AD.Cargar/CargarObjetos`), textos EN en `TextosCalidad.lua` y 7 idiomas en `textos/<loc>/Alfa_1.6.1-medidas.json` | `prueba_161_medidas.lua` |
| 2 | Índice de instructores con un patrón (mismos 485; banco 16 → 5 ms) | `src/Alfa_Nucleo/DatosPropios.lua` (`indiceInstructores`) | `prueba_161_instructores.lua` |

Sin ajustes, migraciones ni textos para el jugador nuevos (solo los de `/alfa rendimiento`).

## Para probar en el juego
1. Instalar la 1.6.1, jugar una sesión normal (abrir Inicio, la Enciclopedia, caminar con la flecha) y **salir normal**.
2. `/alfa rendimiento`: debe decir «su trabajo de fondo más largo: N ms (archivo:línea)», «sus tirones: …» con su causa y
   «su memoria en la sesión: …». Eso decide los siguientes arreglos de la rama 4.

## Pendiente (de `PLAN-1.6.1.md`)
- Rama 4: arreglar lo que digan las medidas nuevas.
- Rama 2: subidas, MacKreel/2878, viajes de la Horda (falta la lista `NAV_LISTA`).
- Rama 3: un contador de uso para Planes (`Usados.lua` es de ajustes: no sirve sin ensuciar «Lo más usado»).
