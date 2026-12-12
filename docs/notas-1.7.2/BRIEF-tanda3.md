# Brief de la tanda 3 de la 1.7.2 (12/12/2026): datos, Enciclopedia y mapa

El plan es `docs/PLAN-1.7.2.md` (puntos 24 a 35). Cada punto trae su base y su meta: mídela tú antes de tocar nada y
otra vez al terminar. Si la base del plan no coincide con lo que mides, dilo; no la acomodes.

## Reglas (las de `CLAUDE.md` del proyecto siguen todas; léelo)
- **Cada arreglo con su prueba que falla primero:** `tools/banco/prueba_172_<nombre>.lua` (parte de
  `tools/banco/plantilla_prueba.lua` y `comun.lua`) y `python -I tools/falla_antes.py tools/banco/prueba_172_<nombre>.lua`
  (debe fallar con HEAD). Lo que solo se puede saber en el juego, dilo en tus notas con lo que hay que mirar.
- **Tu carpeta de armado:** `ALFA_DIST=dist172-<equipo>` en todo (`build.py`, `escena.py`, `falla_antes.py`,
  `globales.py`, `humo.py`…). **Nunca `dist/`, `dist-172a` ni `dist-172base`.**
- **No hagas commit, no uses `git stash`/`checkout`/`reset`, no instales, no publiques.** Otros equipos editan esta misma
  carpeta al mismo tiempo; el coordinador integra, corre `prueba.py` y hace los commits.
- **No corras** `textos.py fuente/generar`, `fabrica.py --aceptar`, `regresion.py --aceptar`, `mapa.py`,
  `nueva_version.py`, `datos.py`, `botin.py`, `aprende.py` ni `prueba.py` completo. Sí tus escenas, las viejas de tu área
  y los guardianes que solo leen (`revisar.py`, `trampas.py`, `globales.py`, `mensajes.py`, `ajustes_vivos.py`, `humo.py`,
  `restringidas.py`, `sin_polestar.py`, `parecido.py --revisar`, `legal.py`, `latidos.py`).
- **Archivos tuyos:** los de tu encargo. Fuera de ellos, solo cambios chicos y aditivos, anotados en tus notas. Si una
  edición falla porque alguien tocó el archivo, vuelve a leerlo.
- **Textos:** el español es la clave (`L["..."]`) y el inglés va en el `Textos.lua` del módulo (bloque `-- 1.7.2`). Las
  traducciones de tus textos nuevos, en `docs/notas-1.7.2/textos-<equipo>.json` con la forma
  `{ "deDE": { "<español exacto>": "<traducción>" }, "frFR": {...}, "ptBR": …, "ruRU": …, "koKR": …, "zhCN": …, "zhTW": … }`.
  Claros, cortos, cálidos y sin tecnicismos; nada cortado ni fuera de su caja.
- **Menos es más:** nada nuevo en el menú, la franja del lobo de Inicio (`P.saludo`) no se toca, ningún aviso nuevo.
  Un ajuste nuevo solo si de verdad hace falta. Si cambias un ajuste de una página propia: `tools/indice_ajustes.py`.
- **Legal:** nada copiado de otros addons ni de páginas web. Datos solo de VMaNGOS/CMaNGOS (`fuentes/`, libres y con
  crédito) y del juego instalado (`tools/casc.py`): números, ids y lugares, nunca textos ni arte de Blizzard.
- **Juego:** nada pesado en combate ni de un jalón (`N.Tarea`, `M.Tarea` de la Enciclopedia), `issecretvalue` antes de
  leer nombres o GUID, nada restringido sin botón seguro (documentación en `referencia/`), nada solo al chat de otros.
  Un `SetScript`/`HookScript` de ratón prende el ratón del marco (usa `K.Enganchar`); una textura tiene una sola
  opacidad; `SetPropagate*` se bloquea en combate; `ceder` nunca dentro de `pcall`; los textos de un cuadro, con
  `N.AgregarLinea/AgregarDetalle/AgregarPista`.
- **Lua 5.1 en el juego** (el banco corre otra): nada de `goto`, `//`, `<const>`.
- **El juego instalado y su WTF son de solo lectura.** La cuenta:
  `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\389859538#1\SavedVariables\Alfa_Nucleo.lua`.
- **Temporales** en `C:\Users\FER15\AppData\Local\Temp\claude\s\569044986493\scratchpad\<equipo>`, no en el proyecto.
- Varias escenas en paralelo: `python -I C:/Users/FER15/AppData/Local/Temp/claude/s/569044986493/scratchpad/corre.py <dist> 3 prueba_x.lua …`
  (3 hilos como mucho: hay tres equipos más trabajando en esta PC).

## Lo que entregas
1. El código y las pruebas, con 0 errores en tus escenas y en las viejas de tu área.
2. `docs/notas-1.7.2/tanda-3-<equipo>.md`: por punto, qué se hizo, base → ahora **medido**, la prueba y si falla con HEAD,
   lo que no se pudo o se hizo distinto y por qué, archivos fuera de tu encargo que tocaste, y qué debe mirar Toxic en el
   juego (un paso corto por punto, solo si hace falta).
3. Un informe final corto: lo hecho con sus números, lo que falta y cualquier riesgo. Si una meta no se alcanzó, dilo.
