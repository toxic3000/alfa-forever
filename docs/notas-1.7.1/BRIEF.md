# Brief común de los equipos de la 1.7.1 (11/12/2026)

Toxic eligió los tres frentes de `docs/PLAN-1.7.1.md` («afinar, no crecer»). Léelo entero antes de empezar: cada
mejora trae su hecho (H), su KPI y su prueba. La 1.7.1 **no agrega áreas**: arregla, mide y quita ruido.

## Reglas (las de `CLAUDE.md` del proyecto siguen todas)
- **Cada mejora con su prueba que falla primero**: `tools/banco/prueba_171_<nombre>.lua` (parte de
  `tools/banco/plantilla_prueba.lua` y `comun.lua`) y `python -I tools/falla_antes.py tools/banco/prueba_171_<nombre>.lua`
  (debe fallar con HEAD). Si algo solo se puede saber en el juego, dilo en tus notas con lo que hay que mirar.
- **Tu carpeta de armado**: `ALFA_DIST=dist171-<equipo>` en todo (`build.py`, `escena.py`, `falla_antes.py`,
  `globales.py`, `humo.py`…). **Nunca `dist/`.**
- **No hagas commit, no instales, no publiques.** El coordinador integra, corre `prueba.py` y hace los commits.
- **No corras** `textos.py fuente/generar`, `fabrica.py --aceptar`, `regresion.py --aceptar`, `mapa.py`,
  `nueva_version.py` ni `prueba.py` completo. Sí tus escenas, las viejas de tu área y los guardianes que solo leen
  (`revisar.py`, `trampas.py`, `globales.py`, `mensajes.py`, `ajustes_vivos.py`, `humo.py`, `lenguas.py`,
  `restringidas.py`, `sin_polestar.py`, `parecido.py --revisar`, `legal.py`, `valor.py`, `latidos.py`).
- **Archivos tuyos**: los de tu encargo. Fuera de ellos, solo cambios chicos y aditivos, anotados en tus notas. Si otro
  equipo es dueño de algo que necesitas cambiar, pídeselo al coordinador en tus notas. Si una edición falla porque
  alguien más tocó el archivo, vuelve a leerlo.
- **Textos:** el inglés en el `Textos.lua` del módulo (bloque `-- 1.7.1 (equipo)`). Las traducciones de tus textos
  nuevos en `textos/<loc>/Alfa_1.7.1-<equipo>.json` (deDE, frFR, ptBR, ruRU, koKR, zhCN, zhTW; clave = el texto en
  español exacto). Textos para el jugador claros, cálidos y sin tecnicismos; nada cortado ni fuera de su caja.
- **Botones nuevos** que no hacen nada visible en el banco: su razón en `tools/botones.json`.
- **Ajustes nuevos:** solo si de verdad hacen falta y alguien los lee; dilo en tus notas (el coordinador corre
  `fabrica.py --aceptar`).
- **Nada en el menú**; la franja del lobo de Inicio (`P.saludo`) no se toca; **menos avisos, no más**.
- **Juego:** nada pesado en combate, `issecretvalue` antes de leer nombres o GUID, nada restringido sin botón seguro
  (documentación en `referencia/`), nada solo al chat de otros, nada copiado de otros addons ni de webs.
  Lecciones del juego: un `SetScript`/`HookScript` de ratón prende el ratón del marco (usa `K.Enganchar`); una textura
  tiene una sola opacidad; `SetPropagate*` se bloquea en combate; `ceder` nunca dentro de `pcall`.
- **Lua 5.1 en el juego** (el banco corre 5.5): nada de `goto`, `//`, `<const>`.
- **Datos reales del juego** (solo leer, nunca escribir): `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\389859538#1\SavedVariables\Alfa_Nucleo.lua`
  (cuenta) y `...\389859538#1\91\Toxic-Darunia\SavedVariables\Alfa_Nucleo.lua` (personaje). Se leen con lupa:
  `.venv/Scripts/python -I C:/Users/FER15/AppData/Local/Temp/claude/s/569044986493/scratchpad/leer_sv.py "<archivo>" medidas errores`
  (lista lo que pesa cada parte y enseña las claves que le pidas, con puntos: `comercio.sondas`).

## Lo que entregas
1. El código y las pruebas, con 0 errores en tus escenas y en las viejas de tu área.
2. `docs/notas-1.7.1/<equipo>.md`: por mejora, qué se hizo, el KPI medido (base → ahora), la prueba y si falla con
   HEAD, lo que no se pudo o se hizo distinto y por qué, ajustes y textos nuevos, archivos fuera de tu encargo que
   tocaste, y **lo que Toxic debe mirar en el juego** (un paso corto por mejora; irá a `/alfa confirmar`).
3. Un informe final corto: lo hecho, lo que falta y cualquier riesgo.
