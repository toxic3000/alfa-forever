# 1.5.0, oleada 3: Alfa sin Polestar en el armado

Vale todo lo de `docs/notas-1.5.0/BRIEF.md` (y los BRIEF de 1.4.7–1.4.9 que cita): barra de calidad, escribir de cero sin copiar, mismo aspecto y comportamiento, mismas rutas de ajustes guardados, pruebas que fallan con HEAD, nada de marca nueva de La Jauría.

**La meta:** al terminar la oleada, `python -I tools/build.py` arma Alfa **sin** `upstream/` (ningún archivo de Polestar convertido, ningún parche de `tools/parches.py`), el addon `Alfa` tiene su propio `.toc` con las mismas SavedVariables y atajos de teclado (Bindings), y `tools/sin_polestar.py --contar` → 0. Nada de Polestar ni de otro addon (GatherLite, pfQuest, OpenMap, TerrainWorldMap) viaja en el paquete, salvo lo que tenga licencia libre y crédito (`docs/LEGAL.md`).

Estado de partida: commit `5dcac1e` (oleadas 1 y 2). Inventario en `docs/SIN-POLESTAR-INVENTARIO.md` (`python -I tools/sin_polestar.py` lo regenera) y pendientes en `docs/notas-1.5.0/integracion.md`.

**Reparto (cuatro agentes a la vez):**
- **A · Interfaz de guías:** `motor/Alfa/UI/GuideFrame.lua`, `Picker.lua`, `StepList.lua`, el Launcher (parche), `TitulosGuia.lua`, `Theme/Widgets.lua` y `Theme/Theme.lua`, los enrutadores `Welcome/WhatsNew/Lookup/Dungeons.lua`, los bloques de compatibilidad de `Options.lua` y los ~370 textos `ns.L` → claves propias en español con traducción propia.
- **B · Lo que el motor aún hace solo:** las partes de `upstream/.../Polestar/` que siguen dando algo al jugador (Alts, Gear, Talents, Rares, Quests, QoL sin reemplazo, Maps/minimapa, Gamepad, Party, Lookup/Search, el núcleo del HUD de la flecha en `Nav/Arrow.lua`), reescritas en Alfa.
- **C · Rutas y datos:** los 335 usos de `src/Alfa_Rutas` (Codex, QuestDB, Lookup, Dungeons, Search, ItemDB, Nav, Pins, Levels) → AlfaDatos, AlfaGuia, N.Viaje, N.Pines, AlfaMazmorras; las guías de oficio como datos propios.
- **D · Armado e instalador:** `tools/build.py --sin-polestar` (luego por omisión), `.toc` propio del addon Alfa, fuera `fetch_upstream.py`, `parches.py`, `motor.py`, `diferir.py`, `tramos.py`, `BASE.json`; el instalador y `instalar.py` quitan las carpetas viejas (Alfa_Codex*, Alfa_Guides*, Alfa_Nav*, Alfa_QuestDB, Alfa_ItemDB, Alfa_<idioma>, …); al entrar, si quedó una carpeta vieja cargada, se apaga y se avisa una vez; migración 7; `legal.py`, créditos y `docs/LEGAL.md` al día; el tope de carga de `tools/perfil.py` (120 ms) se cumple.

Cada uno: notas en `docs/notas-1.5.0/oleada3-<letra>.md`; textos en `textos/<loc>/Alfa_1.5.0-o3<letra>.json`; build en `ALFA_DIST=dist15-o3<letra>`; avisa por mensaje al coordinador si necesitas algo de otra letra. Lo que de verdad no tenga reemplazo: anótalo con precisión (qué pierde el jugador) y pregúntalo al coordinador antes de quitarlo.
