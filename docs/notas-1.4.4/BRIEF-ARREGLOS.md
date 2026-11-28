# Alfa 1.4.4 — arreglar los errores de la revisión de la 1.4.3

Trabajas en `C:\Users\FER15\Downloads\Alfa Forever`. Lee `CLAUDE.md` y `docs/notas-1.4.3/BRIEF-COMUN.md` (mismas reglas: tu `ALFA_DIST=dist-<area>`, solo tus archivos, nada de git, nada de heredoc de Python en Bash: scripts con Write a un archivo; respeta los finales de línea con read_bytes/write_bytes).

Para CADA hallazgo de tu lista:
1. Verifícalo leyendo el código actual. Si no es real, dilo y no lo toques.
2. Escribe un PASO en `tools/banco/prueba_144_<area>.lua` (copia `tools/banco/plantilla_prueba.lua`) que reproduzca lo que vería el jugador y que FALLE con el código de hoy: compruébalo con `python -I tools/falla_antes.py prueba_144_<area>.lua` después del arreglo (arma HEAD = v1.4.3) — debe decir que sí falla con HEAD.
3. Arregla con el cambio mínimo y correcto (el arreglo propuesto es una pista, no una orden).
4. Corre tu escena y las escenas viejas de los archivos que tocaste (deben seguir sin errores).
Al terminar, escribe `docs/notas-1.4.4/<area>.md`: cada hallazgo (real o no), el arreglo, archivo y una línea de CHANGELOG en español e inglés para el jugador. Tu respuesta final: resumen corto y la salida de tu escena y de falla_antes.
