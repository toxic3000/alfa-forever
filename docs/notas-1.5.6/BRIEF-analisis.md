# 1.5.6 — Brief común para el análisis

Toxic pidió para la 1.5.6: «un análisis profundo de todo lo que tenemos, áreas de oportunidad, mejoras y
optimizaciones objetivas y claras, que **se noten** de verdad cuando actualice y entre al juego». Primero el
análisis; él da el visto bueno y luego se trabaja.

## Reglas (lee CLAUDE.md de la raíz: manda sobre todo esto)
- **Solo análisis.** No edites nada de `src/`, `motor/`, `tools/` (salvo escenas nuevas de medición
  `tools/banco/analisis156_<área>_*.lua`), ni `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`. Nada de commits.
- Arma y mide en tu propia carpeta: `ALFA_DIST=dist156-<área> python -I tools/build.py` y
  `ALFA_DIST=dist156-<área> python -I tools/escena.py <escena>` (lo que usa lupa, con `.venv/Scripts/python`).
  `BANCO_FIEL=1` para un banco más parecido al juego; `BANCO_RELOJ_REAL`, `BANCO_ESCALA` si hacen falta.
- **Objetivo y medido.** Cada hallazgo con evidencia: archivo:línea, cifras (ms, KB, cuántos, %), una escena que
  lo muestre o un dato del juego real. Nada de «podría estar mejor» sin número o sin caso concreto.
- **Que se note.** Prioriza lo que el jugador ve o siente al entrar y en la primera hora: rapidez, fluidez,
  claridad, menos ruido, menos clics, cosas que hoy fallan o confunden. Lo invisible solo si tiene un efecto
  que se siente (tirones, memoria, carga).
- Nada copiado de otros addons ni de webs (docs/LEGAL.md). Ninguna atadura a Polestar.
- Antes de proponer algo, revisa en el código y en `docs/notas-1.5.x/` si ya se hizo (docs/PLAN.md estaba atrasado).

## Entrega
Escribe `docs/notas-1.5.6/analisis-<área>.md` en español, claro, con:
1. **Resumen** (5 líneas): lo más importante que encontraste.
2. **Hallazgos ordenados por impacto visible**, cada uno con: qué notaría el jugador hoy · evidencia (archivo:línea,
   cifras, escena) · propuesta concreta · cómo se va a notar después · esfuerzo (S/M/L) · riesgo.
3. **Lo que está bien** (para no tocarlo).
4. **Ideas grandes** (si hay) aparte, con su costo.
Devuelve un resumen corto con tus 10 hallazgos más importantes.
