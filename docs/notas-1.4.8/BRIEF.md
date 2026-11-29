# Instrucciones comunes para los paquetes de la 1.4.8

Todo lo de `docs/notas-1.4.7/BRIEF.md` sigue valiendo (léelo entero, incluida **la barra de calidad**), con estos cambios:
- Notas en `docs/notas-1.4.8/<paq>.md`; textos en `textos/<loc>/Alfa_1.4.8-<paq>.json`; build en `ALFA_DIST=dist8-<paq>`.
- La API nueva está en `docs/notas-1.4.8/base.md`: `N.Cliente` (Cl, reemplaza `A.Compat`), lo nuevo del Kit (`K.ColorClase`, `K.Acento`, `K.Letra`, `K.Medio`, `K.Pixel`, `K.AlCambiarEstilo`, `K.MarcoBajo`, `K.CerrarConEsc`, `K.Animar`, `K.Copiar`), la capa propia `N.Capa` (AlfaCapa), `N.Ventana` y `N.ObjetoListo`.
- **Migrar tus carpetas:** `python -I tools/migrar.py <Modulo>` ya sigue los alias de varias en una línea y trae las tablas de la 1.4.8 (Compat → Cliente, tema/animación/interfaz → Kit, `UIParent` → `Capa`). Corre primero `--ver`, aplica, y arregla a mano lo que diga «NO SE PUDO». Meta de la 1.4.8: en tus módulos, **Compatibilidad e Interfaz del motor en 0** donde ya haya equivalente propio (si falta uno, anótalo en tus notas, no lo inventes en tu módulo).
- **En tus módulos, también:**
  - (U26) donde Alfa contesta «Se puede al salir de combate.» y no hace nada, si la acción es segura: déjala en espera con `N.FueraDeCombate(clave, fn)` y di «Lo abro en cuanto termine la pelea» (texto con traducciones);
  - (U31/U75) los avisos de `revisar.py` de tus archivos: textos técnicos («Codex», «Lua», «/reload») por palabras del jugador, y avisos que mandan a otro lado sin botón → con su botón. Cambia textos con `python -I tools/renombrar_texto.py "viejo" "nuevo"` (cambia código, inglés y los 7 idiomas a la vez).
- `tools/sin_polestar.py --contar` no debe subir en ninguna parte; **no** corras `--aceptar` (lo hago yo al juntar).
