# Instrucciones comunes para los paquetes de la 1.4.7

Lee antes: `CLAUDE.md` (reglas del proyecto), `docs/PLAN-1.4.7-1.5.0.md` (sección 0 y 1.4.7), `docs/notas-1.4.7/base.md` (la base propia `AlfaBase`: nombres exactos, tabla de equivalencias `A.X → N.Y`, cómo usar `tools/migrar.py`), y tus mejoras en `docs/MEJORAS-1.4.7-1.5.0.md` (las que te tocan están en tu encargo).

## Qué hacer
1. **Migrar tus carpetas a la base propia:** `python -I tools/migrar.py <Modulo>` (y a mano lo que diga «NO SE PUDO»). Todo uso del núcleo del motor (eventos, ajustes, comandos, tiempos, ganchos, print) pasa a `N.*`. Los usos de datos (`Codex`, `Lookup`, `QuestDB`, `ItemDB`) pasan a `AlfaDatos` donde ya se pueda (ver base.md); lo de interfaz del motor (`A.UI`, `Theme`, `Widgets`), compatibilidad (`A.Compat`) y navegación (`A.Nav`) se queda para la 1.4.8/1.4.9.
2. **Hacer tus mejoras de la 1.4.7.** Cada una con su prueba en el banco que **falle con el código de antes** (`python -I tools/falla_antes.py <prueba>.lua`) y pase con el nuevo, cuando sea un error o un comportamiento comprobable.
3. **`N.UnaSiNo(clave, seg, fn, o)` / `N.Antirrebote`** ya existen (Reloj.lua): úsalos para los antirrebotes.

## Reglas
- Solo tocas tus carpetas y archivos. Puedes editar los `.toc` de **tus** carpetas. Nada de `CHANGELOG.md`, `CLAUDE.md`, `docs/MEJORAS-*.md` (me dices cuáles hiciste), `tools/prueba.py` salvo que tu encargo lo diga.
- Tu propia carpeta de build: `ALFA_DIST=dist-<paq>` en **todo** build y prueba (`ALFA_DIST=dist-<paq> python -I tools/build.py`, `ALFA_DIST=dist-<paq> python -I tools/escena.py <prueba>.lua`).
- Textos nuevos para el jugador: clave en español, inglés en el `Textos.lua` de tu módulo (`M.EN`), y las 7 traducciones (deDE frFR ptBR ruRU koKR zhCN zhTW) en `textos/<loc>/Alfa_1.4.7-<paq>.json`, con los mismos huecos (%s, %d…). No corras `tools/textos.py generar` (lo hago yo); `estado` sí, con `.venv/Scripts/python`.
- **Ninguna atadura nueva a Polestar:** `python -I tools/sin_polestar.py --contar` no debe subir en ninguna parte.
- **Valores de fábrica:** no cambies ninguno sin una migración (`N.Migracion`, número siguiente libre; pregúntame cuál si dudas) y sin `python -I tools/fabrica.py` limpio.
- Combate y ratón: nada pesado ni `SetAttribute` en combate; reglas del ratón de la 1.4.1 (`K.SinRaton`, `K.Enganchar`, scripts de ratón antes de `EnableMouse(false)`); secretos con `issecretvalue`/`N.Leer`/`N.LeerNumero`.
- Trampas: nunca scripts de Python por heredoc en Bash (usa Write); conserva los finales de línea de cada archivo (`read_bytes/write_bytes`; Git Bash `sed -i` quita los CRLF); `local a, b = X and f()` trunca; en el banco los globales que no existen son un comodín (`rawget`).
- Nada copiado de otros addons ni de webs (`docs/LEGAL.md`).
- No instales, no hagas commit, no publiques.

## Al terminar
- Verde con tu `ALFA_DIST`: `python -I tools/build.py`, `.venv/Scripts/python -I tools/revisar.py`, `.venv/Scripts/python -I tools/humo.py`, tus pruebas nuevas y las viejas de tus módulos (búscalas en `tools/banco` por nombre de módulo).
- Nota en `docs/notas-1.4.7/<paq>.md`: qué migraste, qué mejoras hiciste (por id: R12, O30…), qué quedó y qué revisar en el juego.
- Informe final: archivos cambiados, mejoras hechas por id, conteo de `sin_polestar.py --contar` de tus módulos antes y después, resultados de las pruebas (incluida la prueba de que fallan primero).

## Desde la 1.4.8: la barra de calidad (pedido de Toxic)
La 1.5.0 es la mitad del camino a la 2.0. Todo cambio debe quedar **muy pulcro**: sin detalles, fallas ni malos funcionamientos; probado en el banco antes de darlo por hecho.
- **Óptimo en cualquier PC:** respeta el modo ligero (`N.Ligero`) y equipos modestos; no subas el costo al entrar ni por cuadro (mídelo con `tools/perfil.py` si tocas algo que corre seguido).
- **Para cada estilo de juego:** buenos valores de fábrica para quien no sabe nada (modo Sencillo) y control fino para el experto (modo Completo), sin abrumar.
- **Marca:** no agregues nada nuevo de La Jauría; conserva el tema de Alfa Forever, sus colores y el estilo de las guías tal como están.
