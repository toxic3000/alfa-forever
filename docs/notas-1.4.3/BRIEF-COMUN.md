# Alfa 1.4.3 — reglas comunes para cada agente

Trabajas en el addon **Alfa** (WoW Forever 1.60.1, Lua) en `C:\Users\FER15\Downloads\Alfa Forever`.
Antes de empezar lee `CLAUDE.md` (todo), `docs/PLAN-1.4.3.md` (las 100 mejoras), `docs/ARQUITECTURA.md`,
`docs/KIT.md`, `docs/MAPA.md` y el `LEEME.md` de los módulos que toques. Toxic (el autor) quiere todo en
español de México, textos para el jugador claros, cálidos, sin tecnicismos.

Hay OTROS 8 agentes trabajando a la vez en la misma carpeta, cada uno en su área. Por eso:

1. **Solo editas los archivos de tu área** (te los dice tu encargo). Si necesitas algo de otro módulo,
   úsalo por su API pública (`AlfaBolsas.*`, `AlfaRuta.*`, `AlfaRecoleccion.*`, `AlfaManada.*`, `AlfaLya.*`, ...)
   con guardas (`type(x)=="function"`), o hazlo dentro de tu módulo. No toques `src/Alfa_Nucleo/Kit/*`
   ni `motor/Alfa/UI/Options.lua` salvo que tu encargo lo diga (son del agente de Núcleo).
   Antes de editar un archivo que otro también podría tocar (Textos.lua de tu módulo sí es tuyo), vuelve a leerlo.
2. **Build propio:** usa SIEMPRE tu carpeta: `ALFA_DIST="C:/Users/FER15/Downloads/Alfa Forever/dist-<area>"`
   (bash: `ALFA_DIST=... python -I tools/build.py` y `ALFA_DIST=... python -I tools/escena.py prueba_143_<area>.lua`).
   Nunca uses `dist/` a secas. Nunca corras `tools/prueba.py` completo (tarda y lo corre el coordinador),
   ni `tools/textos.py generar`, ni `tools/mapa.py`, ni `tools/instalar.py`, ni git commit/push/stash/checkout.
   Sí puedes correr `.venv/Scripts/python -I tools/revisar.py` y `tools/humo.py` con tu ALFA_DIST y
   las escenas viejas de tu área (`tools/banco/prueba_14*_<area>*.lua`) para no romper nada.
3. **Prueba de tu área:** `tools/banco/prueba_143_<area>.lua` (copia `tools/banco/plantilla_prueba.lua`,
   ayudantes en `tools/banco/comun.lua`). Cada arreglo de un bug: primero la prueba que FALLA con el código
   viejo (compruébalo: guarda el archivo viejo con `git show HEAD:ruta > dist-<area>/...` o corre la escena
   antes de tu cambio), luego el arreglo y que pase. Cada mejora nueva con al menos un PASO que la ejerza.
   La escena debe terminar sin «ERROR», «FALLA EN» ni «CORTADO». Termina con `RATON_LIMPIO`.
4. **Textos:** cada texto nuevo en español va con su inglés en el `M.EN` del `Textos.lua` de tu módulo, y sus
   traducciones en `textos/<loc>/Alfa_1.4.3-<area>.json` para los 7 idiomas (deDE frFR ptBR ruRU koKR zhCN zhTW),
   con los mismos huecos (%s, %d, |c...|r, \n). Nada de textos cortados (alemán y ruso son los largos).
5. **Reglas del juego** (CLAUDE.md y `docs/REGLAS-BLIZZARD.md`): valores secretos (`issecretvalue` primero,
   `N.Leer`), nada en combate pesado ni con capas que atrapen clics (`K.SinRaton`, `K.Enganchar`; jamás
   `SetScript`/`HookScript` de ratón en marcos del juego ni en anclas invisibles), funciones restringidas
   (`HasRestrictions` en `referencia/.../Blizzard_APIDocumentationGenerated`) solo desde un clic del jugador con
   botón seguro, nada al chat del grupo/canales solo, todo lo que se repite con `N.Cada/N.Una/N.Ticker`.
   Legal (`docs/LEGAL.md`): ideas de otros addons sí; su código, arte, textos o datos de webs, NO.
   Ventanas nuevas: estilo del Kit, movibles con `K.Movible`, compactas.
6. **Antes de hacer cada mejora, revisa en el código que no exista ya** (muchas veces ya existe a medias:
   entonces complétala o mejórala). Si una mejora no se puede hacer bien (falta una API del juego, necesita
   gente real), haz la parte posible y dilo.
7. **Al terminar** escribe `docs/notas-1.4.3/<area>.md` con: (a) cada mejora/arreglo: número del plan,
   qué hiciste, archivos, y una línea para el CHANGELOG en español Y en inglés (estilo del CHANGELOG.md de la
   1.4.2: para el jugador, cálido, sin tecnicismos); (b) lo que no se pudo y por qué; (c) líneas nuevas para
   CLAUDE.md (estilo técnico corto, como las de 1.4.2); (d) lo que Toxic debe probar en el juego real.
   Tu respuesta final: un resumen corto de eso y el resultado de tu escena (pegado).
