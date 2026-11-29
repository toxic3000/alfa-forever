# Alfa 1.4.5 — reglas para cada agente

Trabajas en `C:\Users\FER15\Downloads\Alfa Forever`. Lee primero `CLAUDE.md`, `docs/PLAN-1.4.4.md` (las 30 mejoras; van en la **1.4.5**, la 1.4.4 ya está publicada), `docs/PLAN-SIN-POLESTAR.md` y `docs/notas-1.4.3/BRIEF-COMUN.md` (mismas reglas de trabajo, cambiando: tu área = la que te digan, prueba `tools/banco/prueba_145_<area>.lua`, textos `textos/<loc>/Alfa_1.4.5-<area>.json`, notas `docs/notas-1.4.5/<area>.md`, build `ALFA_DIST=dist-<area>`).

Reglas nuevas de esta versión:
- **Toxic quiere dejar Polestar** (el motor del que salió Alfa): NO agregues dependencias nuevas a Polestar (`A.Compat`, `A.Engine`, `A.Codex`, `A.Lookup`, `A.Guides`, `A.Nav`, `ns.*` del motor, ni parches nuevos en `tools/parches.py`) si se puede hacer con el juego (APIs del cliente) o con código propio de Alfa. Si no hay otra forma, anótalo en tus notas como «atadura nueva a Polestar».
- Nada de datos de otros addons ni de sitios web (`docs/LEGAL.md`).
- Bugs: primero la prueba que falla (`python -I tools/falla_antes.py prueba_145_<area>.lua` contra HEAD = v1.4.4), luego el arreglo.
- Lo que solo se puede confirmar en el juego: agrégalo a `/alfa confirmar` (`N.Confirmar(modulo, lista)` de `src/Alfa_Nucleo/Confirmar.lua`) con «cómo probarlo», y si sirve, un diagnóstico que lo anote en `/alfa errores`.
- Nunca heredoc de Python en Bash (pierde las `\`): scripts con Write a un archivo; respeta finales de línea (read_bytes/write_bytes).
- Al terminar: `docs/notas-1.4.5/<area>.md` con cada mejora (número del plan), archivos, línea de CHANGELOG español/inglés, lo que no se pudo, líneas para CLAUDE.md y qué probar en el juego. Respuesta final corta con la salida de tu escena.
