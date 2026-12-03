# 1.5.7 — Brief común para el análisis

Toxic pidió para la 1.5.7 (02/12/2026): «la siguiente versión con un paquete de optimizaciones y contenido nuevo,
**mejorar el mapa de mazmorras y el seguimiento de las mismas**, y lo que quedó pendiente también». No hay paso
de visto bueno en medio: del análisis sale el plan y se trabaja; al final se le avisa para que pruebe.

## Reglas (lee CLAUDE.md de la raíz: manda sobre todo esto)
- **Solo análisis.** No edites nada de `src/`, `motor/`, `tools/` (salvo escenas nuevas de medición
  `tools/banco/analisis157_<área>_*.lua`), ni `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`. Nada de commits.
- Arma y mide en tu propia carpeta: `ALFA_DIST=dist157-<área> python -I tools/build.py` y
  `ALFA_DIST=dist157-<área> python -I tools/escena.py <escena>` (lo que usa lupa, con `.venv/Scripts/python`).
  `BANCO_FIEL=1` para un banco más parecido al juego; `BANCO_RELOJ_REAL`, `BANCO_ESCALA` si hacen falta.
- **Datos del juego real:** las variables guardadas de Toxic están en
  `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\*\SavedVariables\` y
  `...\Account\*\91\Toxic-Darunia\SavedVariables\` (`Alfa*.lua`). Solo léelas (nunca las escribas, nunca las
  copies al repositorio con nombres de otros jugadores). Sirven para ver qué pasó de verdad: vueltas a mazmorras,
  errores, bloqueos, tiempos (`AlfaNucleoDB.errores`, `AlfaNucleoDB.medidas`, los datos de Mazmorras y de Aprende).
- **Objetivo y medido.** Cada hallazgo con evidencia: archivo:línea, cifras (ms, KB, cuántos, %), una escena que
  lo muestre o un dato del juego real. Nada de «podría estar mejor» sin número o sin caso concreto.
- **Que se note.** Prioriza lo que el jugador ve o siente: claridad, fluidez, menos clics, cosas que hoy fallan o
  confunden. Lo invisible solo si tiene un efecto que se siente (tirones, memoria, carga).
- Nada copiado de otros addons ni de webs (docs/LEGAL.md): ideas sí, su código, arte, textos o datos no.
  Ninguna atadura a Polestar. Las funciones restringidas del juego (`referencia/`, `HasRestrictions`) no se usan
  desde Alfa; nada en combate que el juego prohíba (CLAUDE.md, «Combate» y «Textos secretos»).
- Antes de proponer algo, revisa en el código y en `docs/notas-1.5.x/` si ya se hizo.

## Entrega
Escribe `docs/notas-1.5.7/analisis-<área>.md` en español, claro, con:
1. **Resumen** (5 líneas): lo más importante que encontraste.
2. **Hallazgos ordenados por impacto visible**, cada uno con: qué notaría el jugador hoy · evidencia (archivo:línea,
   cifras, escena, dato real) · propuesta concreta (qué archivos tocar) · cómo se va a notar después · esfuerzo
   (S/M/L) · riesgo.
3. **Lo que está bien** (para no tocarlo).
4. **Para repartir:** los archivos que tocaría cada propuesta, para que dos equipos no choquen.
Devuelve un resumen corto con tus hallazgos más importantes (máximo 12).
