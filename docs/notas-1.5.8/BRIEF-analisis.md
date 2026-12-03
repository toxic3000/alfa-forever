# 1.5.8 — Brief común para el análisis («la navegación, de raíz»)

## Lo que dijo Toxic (02/12/2026, probando la 1.5.7 en el juego)
«El navegador, la ruta, la flecha no sirven, son un fiasco.» Humano guerrero de la Alianza, nivel 35, en Ventormenta,
quiere subir Cocina de 225 al siguiente rango (Artesano): «me manda a sitios donde no es, o literalmente me manda a dar
vueltas que nada que ver». «Desde la 1.4.6 arrastramos problemas: la flecha, la línea punteada del mapa.» «En la versión
anterior (la de Polestar) a veces parecía que te mandaba por un lugar que no era, pero caminabas 1 o 2 segundos más, se
actualizaba y ¡pum!, ya te mandaba la ruta correcta. Ahorita ni eso.» Pide **la solución de raíz definitiva**: analizar,
rediseñar si hace falta, que funcione. Permite estudiar el sistema anterior (`upstream/`, Polestar y Shortest Path
Forever): **nada de copiar y pegar**; si de allá hace falta una función, se reimplementa aquí con nuestros datos.

## Reglas (lee CLAUDE.md de la raíz: manda sobre todo esto)
- **Solo análisis.** No edites `src/`, `motor/`, `tools/` (salvo escenas nuevas `tools/banco/analisis158_<área>_*.lua` y
  scripts tuyos en `docs/notas-1.5.8/<área>/`). Nada de commits, nada en `dist/`.
- Arma en tu carpeta: `ALFA_DIST=dist158-<área> python -I tools/build.py`. Para comparar con la 1.4.6 (la de Polestar),
  usa un worktree de git en una carpeta temporal (`git worktree add <tmp> v1.4.6`) y arma ahí; bórralo al terminar.
- **El banco no basta**: la 1.5.x pasaba el banco y en el juego falla. Cada conclusión debe explicar por qué el banco no
  lo vio y cómo lo vería (reloj real `RELOJ_FIEL()`/`BANCO_TEMPORIZADORES_REALES=1`, `BANCO_FIEL=1`, movimiento real del
  jugador, datos reales de Senderos/Viajes, el presupuesto de `N.Tarea` de verdad).
- **Datos reales del juego:** `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\389859538#1\...` (solo
  leer; nunca escribir ni copiar al repo con nombres de otros). OJO: los `Alfa*.lua` de ahí son del **01/12 22:08**: no se
  han vuelto a escribir aunque Toxic salió del juego varias veces (lo investiga el área «guardado»). Si después aparecen
  más nuevos (Toxic hará /reload), léelos.
- Cada hallazgo con evidencia: archivo:línea, cifras, una escena que lo reproduzca, y qué vería el jugador.
- Nada copiado de otros addons ni de webs (`docs/LEGAL.md`); ideas y algoritmos sí, reimplementados.

## Entrega
`docs/notas-1.5.8/analisis-<área>.md` en español: **Resumen** (5 líneas), **Causas raíz** (ordenadas por cuánto pesan en
lo que ve Toxic), **Propuesta de rediseño** concreta (qué archivos, qué cambia, cómo se prueba que en el juego sí
funciona), **Lo que está bien** y **Para repartir**. Devuelve un resumen corto (máximo 12 puntos).
