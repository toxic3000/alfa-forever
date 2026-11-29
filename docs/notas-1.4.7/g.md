# 1.4.7 — paquete G (Núcleo, herramientas y banco)

Build propio: `ALFA_DIST=dist-g`. Textos: `textos/<loc>/Alfa_1.4.7-g.json` (23 claves; inglés en `src/Alfa_Nucleo/Textos.lua`).
Prueba nueva: `tools/banco/prueba_147_nucleo.lua` (15 pasos; **falla con HEAD**: `tools/falla_antes.py`).

## Migración
`src/Alfa_Nucleo/*` ya lo había migrado el coordinador (`tools/migrar.py --ver Alfa_Nucleo`: 0 cambios).
`sin_polestar.py`: Alfa_Nucleo **164 → 164** (todo lo que queda es de la 1.4.8+: `A.UI` 43, `A.Theme` 53,
`A.Gamepad` 19, `A.Engine` 10, `A.Widgets` 9, `A.Compat` 6, `A.Maps` 6, `A.Nav` 4, `A.Codex` 3 —el
`IsLoaded` del Codex en Momentos.lua—, y sueltos). Nada nuevo: la ventana de `/alfa errores` es del Kit (sin `A.UI.ShowCopy`).

## Mejoras hechas
| Id | Qué | Dónde |
|---|---|---|
| R1 | `/alfa errores` (ventana del Kit `AlfaErrores`: lista para copiar, «Copiar», «Borrar la lista», «Volver a encender»; `/alfa errores copiar`, `/alfa errores borrar`). `N.VerErrores(como)`, `N.VentanaErrores()` | `Errores.lua` |
| R2 | La pila viaja con el error: `N.Correr(fn, ...)` (xpcall sin cierre nuevo por llamada) + `N.AvisarError(err, pila)` + `N.PasarError`; `e.pila` = hasta 3 líneas `Alfa_*/archivo.lua:n` (`N.PilaCorta`), también en el texto para copiar. Lo usan el reloj (`Reloj.lua`), `N.FueraDeCombate` (`Nucleo.lua`) y `N.DeUnidad/N.Juntar/N.PorPrefijo` (`Eventos.lua`) | `Nucleo.lua`, `Errores.lua` |
| R4 | El manejador se vuelve a poner delante en PLAYER_LOGIN y en cada ADDON_LOADED; sin vueltas sin fin si el otro manejador nos llama de vuelta (`pasando`, `original`) | `Errores.lua` |
| R5 | Tarea apagada tras 5 fallos: se anota en `/alfa errores` («Alfa apagó la tarea «x»…»), mensaje `ALFA_TAREA_APAGADA`, `N.TareasApagadas()`, `N.ReencenderTarea(clave|nil)` | `Reloj.lua` |
| C2 | `AD.Lugares` no guarda una lista vacía cuando hay puntos en el mundo (C_Map aún no responde) | `DatosPropios.lua` |
| C3 / R13 | `AD.Cargar` guarda el motivo de LoadAddOn (`AD.Motivo() -> código, texto`), reintenta tras ADDON_LOADED si el motivo se arregla solo, exige todos los tipos (`AD.TIPOS`, `AD.Faltan`; a medias = `INCOMPLETO`), `AD.Activar()`; `/alfa datos` dice el motivo y, apagado, ofrece «Activar» | `DatosPropios.lua` |
| C9 | `Mp.ZonaEn` acota x = 1 / y = 1 a la última casilla (como `zona_en`); fuera del mapa, 0 | `Mapas.lua` |
| C61 | `N.Numero` redondea a un decimal antes (12.97 → «13»; −0.01 → «0») | `Nucleo.lua` |
| O5 | `N.Ligero()` guardado; SETTING_CHANGED de `nucleo.ligero`, `nucleo` o restablecer lo refresca | `Reloj.lua` |
| O6/O9 | (ya hechos) prueba en el banco: no reinicia el plazo, corre la función más nueva, `N.Antirrebote == N.UnaSiNo` | `prueba_147_nucleo.lua` |
| O10 | `N.Get/N.Set` arman la ruta una vez (`N.RutaAjuste`) | `Nucleo.lua` |
| O13 | `K.Hex` guardado por token hasta el siguiente `K.Repintar` (`K.genPintado`) | `Kit/Tokens.lua` |
| O15 | `K.Encajar` recuerda texto + ancho + roles + generación: lo mismo no vuelve a medir | `Kit/Tokens.lua` |
| O16 | Raton.lua: MODIFIER_STATE_CHANGED solo con Mayús, una revisión cada 0,5 s (`N.UnaSiNo`), nada en combate; Movible.lua: la búsqueda tras ADDON_LOADED con `N.UnaSiNo` | `Kit/Raton.lua`, `Kit/Movible.lua` |
| R66 | `tools/red.py` (tabla de letras de la Red desde el código, falla si una se repite) → `docs/RED.md`; línea **RED** en `prueba.py` | `tools/red.py` |
| R67 | El banco atrapa errores como el juego: `geterrorhandler`/`seterrorhandler` de verdad (en `mock.lua`), y los errores de scripts, ganchos, temporizadores y archivos pasan por el manejador puesto (`BANCO_ERROR(dónde, e)`, `BANCO_MANEJADOR`) | `tools/banco/mock.lua`, `api.lua` |
| R68 | «ESCENA SIN FIN» en `prueba.py` (sin «PRUEBA:» y «errors:»); 34 escenas viejas con `PRUEBA_FIN("...")` al final | `tools/prueba.py`, `tools/banco/prueba_*.lua` |
| R69 | `tools/trampas.py` (`local a, b = X and f()`, `tonumber(N.Leer(`, `ShowUIPanel(` en src/, `pairs(` en un bucle que cede); las 13 de antes en `tools/trampas.json` (`--aceptar`), una nueva falla (línea **TRAMPAS**) | `tools/trampas.py` |
| R70 | `empaquetar.py`: versión de cada .toc, Alfa_Datos con sus datos y licencias, `legal.py` + NOTICE, nada de desarrollo, sello `Alfa/SELLO-ALFA.txt` (versión, commit, si había cambios), tamaños por carpeta contra el zip anterior (AVISO); `--revisar` sin escribir; respeta `ALFA_DIST` | `tools/empaquetar.py` |
| O1 | `tools/memoria.py`: desglose de AlfaNucleoDB / AlfaNucleoCharDB / AlfaDB.settings por clave desde `respaldos/WTF-*.zip` (`--todos`: la serie); techos (`TOPES`) que `prueba.py` ya leía con `memoria.revisar()` | `tools/memoria.py` |
| O2 | Ráfagas nuevas en `perfil.lua`: NAME_PLATE_UNIT_ADDED, SPELL_UPDATE_COOLDOWN, CHAT_MSG_LOOT, GET_ITEM_INFO_RECEIVED, MODIFIER_STATE_CHANGED, UNIT_SPELLCAST_SUCCEEDED party1, UNIT_AURA raid1..40 | `tools/banco/perfil.lua` |
| U31 (regla) | `revisar.py` avisa (no falla) de claves `L["..."]` con «Codex», «Lua» o «/reload» (`TECNICAS_OK` para excepciones). Hoy: 38 (16 en src/, 22 en motor/) | `tools/revisar.py` |
| U75 (regla) | `revisar.py` avisa (no falla) de avisos/vacíos que mandan a otro lado («Préndelo en/abajo», «Actívalo en», «Ve a», «Escribe /alfa») sin botón en su tabla. Hoy: 4 | `tools/revisar.py` |

## Otros cambios
- `Zonas.lua`: los 6 `tonumber(N.Leer(llamar(...)))` → `N.LeerNumero((llamar(...)))` (además, `llamar` devuelve varios valores y el segundo hacía de «otro» en `N.Leer`).
- `Momentos.lua`: `reloj()` solo devuelve números (quita los 2 AVISO de `humo.py`).
- `prueba_129_nucleo.lua` / `prueba_131_nucleo.lua`: cambian también `N.CuentaNueva` (el código ya lee la base, no `A.IsNewAccount`); la 129 borra los errores antes de «sin errores» (la tarea que falla a propósito ahora se anota, R5) y, con el manejador de verdad del banco (R67), se vuelve a encadenar con `BANCO_MANEJADOR` y simula que BugGrabber se queda con el manejador.
- `prueba_141_raton.lua`: tras soltar Mayús corre el reloj (`T()`): la guardia ahora va medio segundo después (O16).

## Pruebas (con `ALFA_DIST=dist-g`)
- `build.py`, `revisar.py` (sin errores; 38 + 4 avisos de U31/U75), `humo.py` (0 errores, 0 avisos), `textos.py estado` (todo listo).
- `prueba_147_nucleo.lua` 15/15; `falla_antes.py`: sí falla con HEAD.
- `prueba.py` completo: lo mío en verde (129, 131, 141, 143_nucleo, nucleo, kit, ajustes, botones, letras, 140_dia, 147_*). Quedaba en rojo, de otros paquetes: `prueba_137c_bugs` (`AlfaNucleoDB.aprende.m` crece por vuelta: paquete E) y `POLESTAR SUBE` en Comodidades/Compatibilidad/Motor de guías/Navegación de `src/` (Alfa_Nucleo no subió).

## Para el coordinador / otros paquetes
- **Diagnóstico (paquete C):** puede ofrecer «Volver a encender» con `N.TareasApagadas()` y `N.ReencenderTarea()`; `Rs.CopiarErrores` puede llamar a `N.VerErrores("copiar")` (sin `A.UI.ShowCopy`).
- **Base (coordinador):** los repartos de `N.Evento` y `N.Escuchar` en `motor/Alfa/Base` siguen con `pcall`; para que lleven pila, `B.Error` puede usar `N.Correr`/`N.PasarError(err, pila)` (están en `AlfaNucleo`).
- **Paquete B (`tools/datos.py`):** `zona_en` con un `px` negativo devuelve la primera zona (`int()` trunca hacia 0 y `i < cuenta` sale de inmediato); el de Lua ahora da 0.
- **Paquete E:** `src/Alfa_Manada/Red.lua` estuvo un rato roto (`cortar`: un patrón con `\192-\255` perdió las `\` por un heredoc); ya estaba arreglado al final.
- Las 13 trampas aceptadas (`tools/trampas.json`): Equipo.lua 2, Censo.lua 4, MisionesColor 1, Pescador 1, Cerrar 1, Diario 1, Rastreador 2 (`tonumber(N.Leer(`) y Subasta.lua:128 (`pairs` con `M.Ceder` dentro). Al arreglarlas, `python -I tools/trampas.py --aceptar`.
- Textos con palabras técnicas (U31) y los 4 sin botón (U75): `.venv/Scripts/python -I tools/revisar.py` los lista.
- `docs/MAPA.md` y `docs/RED.md` se regeneran con `tools/mapa.py` / `tools/red.py` cuando cambie algo.

## Revisar en el juego
- `/alfa errores`: abre la ventana; «Copiar» deja el texto seleccionado (Ctrl+C); `/alfa errores borrar`.
- Con BugSack/BugGrabber o otro addon de errores: los errores siguen llegándole y Alfa no los cuenta dos veces.
- `/alfa datos` con Alfa_Datos apagado en la lista de addons: sale «Activar» y lo carga sin recargar.
- Soltar Mayús muchas veces seguidas no da tirones (la guardia del ratón corre una vez cada 0,5 s).
