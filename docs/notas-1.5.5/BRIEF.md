# 1.5.5 — Brief común para cada equipo

Versión: 1.5.5 (ya abierta con `tools/nueva_version.py`). Tema: «sin pendientes»: cerrar TODO lo que quedó pendiente en las notas de la 1.5.1 a la 1.5.4. Lo que de verdad no se pueda, se dice por qué en tus notas. Toxic la instalará y la probará en el juego.

## Reglas (lee CLAUDE.md de la raíz: manda sobre todo esto)
- Todo en español de México; textos para el jugador claros, cálidos y sin tecnicismos. Textos nuevos con `L["..."]`.
- **Prueba que falla primero:** cada bug se reproduce en el banco ANTES de arreglarlo. Comprueba que falla con el
  código viejo (`python -I tools/falla_antes.py` o copiando el archivo de `git show HEAD:...` a tu dist) y que pasa
  con el arreglo. Nada de «debería estar bien».
- Arma y prueba en tu propia carpeta: `ALFA_DIST=dist155-<letra>` (ej. `ALFA_DIST=dist155-a python -I tools/build.py`
  y `ALFA_DIST=dist155-a python -I tools/escena.py prueba_155_<area>.lua`). Nunca uses `dist/` (es del coordinador).
- Tu prueba nueva: `tools/banco/prueba_155_<area>.lua` (copia la forma de `tools/banco/plantilla_prueba.lua`,
  ayudantes en `tools/banco/comun.lua`). Corre también las escenas viejas de los archivos que toques
  (busca con grep en `tools/banco/` quién usa tus funciones).
- Después de tocar textos/<loc>/*.json corre .venv/Scripts/python -I tools/textos.py generar (si no, no llegan al juego).
- Toca SOLO los archivos de tu área (lista en tu encargo). Si necesitas algo de otro archivo, anótalo en tus notas
  para el coordinador en vez de editarlo.
- Textos nuevos: inglés donde lo pide el módulo (su `Textos.lua` / `M.EN`, mira cómo lo hacen los vecinos) y las 7
  traducciones en `textos/<loc>/Alfa_1.5.5-<area>.json` (deDE frFR ptBR ruRU koKR zhCN zhTW). Revisa con
  `python -I tools/textos.py estado`.
- Combate: nada protegido en combate (`N.FueraDeCombate`), nada pesado por cuadro, valores secretos con
  `issecretvalue`/`N.Leer`. Un ancla invisible: `K.SinRaton`. Ganchos a marcos del juego: `K.Enganchar`.
- Nada copiado de otros addons ni datos de webs (docs/LEGAL.md). Ninguna atadura a Polestar (`tools/sin_polestar.py` en 0).
- Ajustes nuevos: registrar su valor de fábrica como lo hacen los vecinos y correr `python -I tools/fabrica.py`
  (si cambia lo esperado, explícalo en tus notas; no corras `--aceptar`).
- Python en Windows: escribe los scripts con Write a un archivo; usa `read_bytes/write_bytes` para no cambiar finales
  de línea. No uses heredocs con `\`.
- NO hagas commit, ni build en `dist/`, ni instales, ni toques `CHANGELOG.md`, `tools/alfa.json` o `CLAUDE.md`.

## Al terminar
Escribe `docs/notas-1.5.5/<area>.md`: qué arreglaste/mejoraste (con archivo), qué prueba lo cubre y que falló antes,
qué escenas viejas corriste, qué quedó pendiente, y **3-6 cosas para revisar en el juego**. Y una lista corta de
líneas para el CHANGELOG (español e inglés, en lenguaje de jugador; nunca decir que se quitó Polestar u otro addon).
