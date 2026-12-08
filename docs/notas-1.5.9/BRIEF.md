# 1.5.9 — Brief común para cada equipo («más ligera y más completa»)

Versión 1.5.9, ya abierta (`tools/nueva_version.py`). Plan: `docs/PLAN-1.5.9.md`. Cada punto ya tiene análisis con
archivo y cifras (citados en el plan): léelo antes de empezar; vence sus cifras de «antes» y mide el «después».

## Reglas (CLAUDE.md de la raíz manda sobre todo esto)
- Todo en español de México; textos para el jugador claros y cálidos, con `L["..."]`, inglés en el `Textos.lua` del
  módulo y las 7 traducciones en `textos/<loc>/Alfa_1.5.9-<área>.json`; luego `.venv/Scripts/python -I tools/textos.py generar`.
- **Prueba que falla primero** (`tools/banco/prueba_159_<área>.lua`, confirmada con `python -I tools/falla_antes.py`).
  Lo que se juegue en el tiempo, con el banco que camina de la 1.5.8 (`docs/notas-1.5.8/banco.md`: `BANCO_FIEL=1`,
  `RELOJ_FIEL()`, `CAMINANTE`, `ENTRAR_FIEL`). Lo que pesa, con `prueba_150_carga_entrada` corrida sola.
- Arma en tu carpeta: `ALFA_DIST=dist159-<área> python -I tools/build.py`; nunca `dist/` sin `ALFA_DIST`. Antes de
  terminar, `python -I tools/prueba.py` con tu `ALFA_DIST` y anota lo que falle que no sea tuyo.
- Juego real: nada pesado en un cuadro, nada en combate que el juego prohíba, valores secretos con `N.Leer`/`N.LeerNumero`.
- Nada copiado de otros addons ni de webs (`docs/LEGAL.md`); ninguna atadura a Polestar; lo que salga del juego
  instalado, solo números (como Senderos), con su línea en `docs/LEGAL.md`.
- Python en Windows: scripts con Write y `read_bytes/write_bytes`; tus temporales con prefijo `<área>_`; no metas el
  scratchpad común al `sys.path`.
- **No hagas commit**, ni build en `dist/`, ni instales, ni toques `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`,
  `src/Alfa_Bienvenida/Novedades.lua` ni `src/Alfa_Lya/LoNuevo.lua`.

## Archivos: quién es dueño
**Toque fino** = solo con Edit, en lo que dice la tabla, sin reescribir. Los `Textos.lua`, `.toc`, `tools/prueba.py`,
`tools/legal.py` y `tools/empaquetar.py` son de toque fino para todos (bloque `-- 1.5.9 (<área>)`).

| # | Área | Dueño de |
|---|---|---|
| 1 | diferido | `tools/build.py`, nuevos `tools/diferidos.py`/`tools/compilar.py`, nuevo `src/Alfa_Nucleo/Diferido.lua`, `tools/revisar.py`, `tools/humo.py`, y los «talones» de lo que difiera en: `src/Alfa_Lya/` (Lore, Saberes y lo que no se use al entrar), `src/Alfa_Builds/` (las clases), `src/Alfa_Bienvenida/` (Escritorio*, Asistente, Perfiles…), `src/Alfa_Pesca/` (vistas), `src/Alfa_Enciclopedia/`, `src/Alfa_Rutas/` (Oficios*, Conseguir, Planes, Biblioteca… NUNCA el motor de guías `Motor*.lua` ni `Guias.lua`) |
| 2 | memoria | `motor/Alfa/Viaje/*`, `motor/Alfa/Nav/*`, `src/Alfa_Mundo/*`, `src/Alfa_Nucleo/Medidas.lua`, `src/Alfa_Nucleo/Reloj.lua`, y lo que encuentres que retiene memoria FUERA de los archivos del equipo 1 (si cae en uno de ellos, pídelo en «Para el coordinador») |
| 3 | guias | `tools/guias.py`, `tools/guias_caminos.py`, `tools/guias_caminos.json`, `src/Alfa_Guias*` (generados), `tools/guias_resumen.json` |
| 4 | planos | `src/Alfa_Mazmorras/MapaDentro.lua`, `Brujula.lua`, `Piezas.lua`, nuevos `tools/planos*.py` y `src/Alfa_Mazmorras_Planos/` (generado), y lectura (sin cambiarlos) de `tools/casc.py`/`tools/senderos*.py` |
| 5 | banco | `tools/banco/comun.lua`, `tools/banco/api.lua`, `tools/banco/mock.lua`, `tools/banco/prueba_158_*.lua`, `tools/escena.py` |

## Al terminar
`docs/notas-1.5.9/<área>.md`: qué hiciste, antes y después medido, la prueba que falló antes, lo que no se pudo, «Para el
coordinador», qué revisar en el juego, y líneas de CHANGELOG en español e inglés. Devuelve un resumen corto.
