# 1.9.0, frente «batería»: lo que se hizo

H (hipótesis): el banco ya tenía una batería por versión (1.8.2 a 1.8.9), pero nadie las corría juntas, ningún día de juego las mezclaba, y había módulos y combinaciones sin escena. Un solo comando, una corrida larga y un informe en español dicen cuánto se probó y qué falló.

KPI antes -> ahora: baterías corridas con un comando 0 -> 10; escenas `prueba_190_*` 0 -> 5; reglas de `nunca.lua` 10 -> 11; puntos de `/alfa confirmar` de la 1.8.x 0 -> 8; archivos que ninguna escena nombra: medidos (37 en 18 módulos).

1. **`tools/bateria.py`**: corre las baterías de la 1.8.2 a la 1.8.9 con más semillas que `prueba.py` (la flecha 150 partidas, misiones 500, destinos 3 000, tiradas 264...), 8 a la vez, respeta el candado (15/30 min), `--rapida` (unos 2 min), `--autoprueba` y reintento de las escenas que miden milisegundos (parpadeos). Escribe `docs/notas-1.9.0/bateria.md`: qué se probó y cuántas veces, errores por módulo y por versión (`tools/bateria_versiones.json`), cobertura y lo que el banco no puede probar.
2. **`prueba_190_dia_largo.lua`**: un día de juego con todo (entrar, 25 misiones, mazmorra con secretos, grupo, tiradas de 40, bolsas llenas, banco de 200, subasta de 200, correo, muerte, /reload, salir), con las 32 páginas; falla con un error, un bloqueo, una pieza que crece tres días seguidos, más de `N.AVISOS_POR_MINUTO + 2` avisos en un minuto, más de 12 globos de Lya o un cuadro de más de 500 ms. Con `BANCO_DIA_FUGA_FALSA=1` mete una fuga para ver que la prueba la atrapa.
3. **Errores por versión**: tabla en el informe, sacada de las notas 1.8.2 a 1.8.9 (10 arreglados y 5 anotados).
4. **`/alfa confirmar`**: `src/Alfa_Nucleo/Confirmar190.lua` registra cinco puntos de ojo (flecha al bajar del barco, Lya en grupo, banco con bolsas llenas, consejo largo de un jefe, páginas nuevas) y tres que se marcan jugando; textos en `textos/<loc>/Alfa_1.9.0-bateria.json`. Prueba `prueba_190_confirmar.lua` (falla con HEAD).
5. **`docs/notas-1.9.0/pruebas-juego.md`**: 22 puntos, 30 minutos, por lugar, cada uno con lo que debe ver y qué hacer si no.
6. **`prueba_190_combinaciones.lua`**: letra grande + daltonismo + PC lenta (topes de ms) y, con `tools/bateria.py`, letra grande en español, alemán y ruso (nadie probaba esa mezcla).
7. **Regla N11 «colores»** en `nunca.lua` (texto visible con color sin cerrar), probada con `prueba_190_nunca.lua` y sobre 228 escenas sin falsos positivos.
8. **Módulos sin escena**: `prueba_190_motor_poco.lua` (Reemplazos, PartyChat, Toast) y, en `tools/cobertura.py`, la sección «Archivos que ninguna escena nombra» y «Líneas que corrieron de verdad» (gancho `BANCO_COBERTURA` en `tools/banco/run.py`).
9. **Parpadeos de tiempo**: una escena que mide milisegundos se repite hasta dos veces antes de contar como falla (se vio en `prueba_184_pc_lenta`: 114-121 ms contra 110 según la carga de la PC).
10. **Ajustes de la batería** al tope de muestras chicas (`prueba_186_destinos_azar`) y el bolsillo del mapa a pie contado aparte en `prueba_186_caminatas`.

## Errores reales
- Ninguno de Alfa arreglado en el código. Apuntado: en el Este, semilla 7 de las caminatas, un camino a pie de 121 yd sale en sentido contrario al destino (acaba a 906 yd de un destino a 867) y el caminante se queda: es el bolsillo del mapa a pie de Piedramar de la 1.8.6; pasa por la flecha de Alfa, pero el dato es del mapa de senderos. Queda contado aparte (hasta uno de cada 14).
- Fallas de la propia batería, arregladas: fuga falsa por contar el día 1 (carga) en la corrida de 3 días; tope de destinos del 2 % con 150 muestras; tiempo de ciudades (600 s).

## No se puede probar en el banco
Está en el informe: respuestas reales de Forever, milisegundos de su PC, cómo se ve, datos de lugares, otras personas, pantallas de carga reales, horas de juego.
