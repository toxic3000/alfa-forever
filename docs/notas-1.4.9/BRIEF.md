# Instrucciones comunes para los paquetes de la 1.4.9 (navegación propia)

Todo lo de `docs/notas-1.4.7/BRIEF.md` y `docs/notas-1.4.8/BRIEF.md` sigue valiendo — **léelos enteros, sobre todo la barra de calidad**: esta versión Toxic la pidió **extra pulcra** (nada de detalles, fallas ni malos funcionamientos; óptima en cualquier PC; para el novato y para el experto). Cambios:
- Notas en `docs/notas-1.4.9/<paq>.md`; textos en `textos/<loc>/Alfa_1.4.9-<paq>.json`; build en `ALFA_DIST=dist9-<paq>`.
- API nueva: `docs/notas-1.4.9/base.md` (`N.Viaje` = AlfaViaje: Destino, Ruta, Estimar, NodosConocidos, Distancia…; el paquete `Alfa_Viajes`; la tabla de `tools/migrar.py` `Nav.X → N.Viaje.Y`).
- **Nuevo en el Núcleo:** `N.AlDiario(clave, fn)` (`src/Alfa_Nucleo/Diario.lua`): `fn(gen, firma)` una vez por ráfaga y solo si el registro de misiones cambió; `N.Diario()` → gen, firma. Úsalo en vez de escuchar `QUEST_LOG_UPDATE` cada uno.
- **Migrar tus carpetas:** `python -I tools/migrar.py --ver <Modulo>` y luego sin `--ver`. Meta de la 1.4.9: en tus módulos, **Navegación, Mapas y Raros del motor en 0** donde haya equivalente propio; lo que no tenga, anótalo (no lo inventes en tu módulo).
- Las pruebas viejas que simulaban `A.Nav`/`A.Compat` del motor: simula también `N.Viaje`/`N.Cliente` («puente 1.4.9»), igual que se hizo en la 1.4.8.
- `tools/sin_polestar.py --contar` no debe subir; no corras `--aceptar`. `tools/fabrica.py` sin cambios salvo los que tu encargo pida (con su migración).
