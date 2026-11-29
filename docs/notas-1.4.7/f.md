# 1.4.7 — paquete F: los archivos de Alfa dentro del motor (`motor/Alfa/**`)

Carpeta de build: `ALFA_DIST=dist-f`. Sin textos nuevos para traducir (ver U27).

## Migración a la base propia

- `python -I tools/migrar.py --motor` sobre los 21 archivos de `motor/Alfa/` (sin `Base/`): 544 cambios en 17 archivos (`ns.X` → `B.X`, `local B = AlfaBase` arriba). En `Nav/Arrow.lua` y `Rares/Toast.lua` ya había un `local B` dentro de funciones (`K.Bando()`, `ns.QoL.Buttons`): ahí quedó `AlfaBase.X` directo, sin `local B` arriba (para no tapar ni ser tapado).
- A mano:
  - `Core/Reemplazos.lua`: los desvíos con `B.Desviar(msg, fn)` (ya no `ns.DesviosDeMensajes`; el puente sigue dejando `ns.DesviosDeMensajes = B.Desvios` para quien lo lea); `reportar(err)` → `B.Error(err)` (anota en el informe y avisa, con el freno de 30 s).
  - `Theme/Widgets.lua:390`: `ns.Hooks.OnItemClick(...)` → `B.AlClicObjeto(...)`.
  - `Nav/Alerts.lua` y `Rares/Toast.lua`: `local A = N.A; local get = A and A.Get` → `B.Ajuste` / `AlfaBase.Ajuste`.
  - `Nav/Arrow.lua`: `ns.ArrowHidden()` → `AlfaBase.Oculto() and not AlfaBase.OcultoConFlecha()` (lo mismo que hacía el motor).
  - `UI/Options.lua`: `ns.ToggleHidden()` → `B.Ocultar(not B.Oculto())`.
  - `ns.version` → `B.version` (Widgets ×3, Options, Welcome).
- Se queda (no es del núcleo): `ns.CharState` (motor de guías, 1.5.0), `ns.UI/Theme/Widgets/Anim/Gamepad/UIParent` (interfaz, 1.4.8), `ns.Nav/Transit/Timed/RoutePlan/Party/GuideShown` (navegación y guías, 1.4.9/1.5.0), `ns.stage`.

### Conteo (`python -I tools/sin_polestar.py --contar`)

| Parte | Antes | Después |
|---|---:|---:|
| motor: Núcleo del motor | 871 | 318 |
| motor: Ganchos del motor | 3 | 0 |
| motor: Interfaz del motor | 1908 | 1905 |
| motor: Navegación | 177 | 176 |

Ninguna parte de `motor:` sube. **Los nombres del encargo** (`RegisterEvent/UnregisterEvent/On/Off/Fire/Get/Set/GetDefault/RegisterDefaults/ResetSettings/DB/After/NewTicker/NewTimer/Safe/SafeCall/RegisterCommand/RunCommand/Print/Hooks/OnInit/OnLogin/Hidden/...`) quedan en **0** usos de código en los 21 archivos (solo en comentarios). Lo que todavía cuenta como «Núcleo» en `motor/` son nombres que `sin_polestar.py` no conoce y manda a esa cubeta por omisión (`PARTES`):

- propios de Alfa: `ns.T` (133, Theme.lua lo define), `ns.L`/`ns.LC`/`ns.EN` (textos), `ns.Reemplazos/Reemplazo/ReemplazoVisible/Reemplazar` (Core/Reemplazos.lua), `ns.TituloDeGuia/FORMAS_TITULO` (Interfaz/TitulosGuia.lua);
- del motor pero de otras partes: `Gamepad`, `UIParent` (interfaz), `Transit`, `Timed`, `RoutePlan`, `Party`, `GuideShown`, `NewQuests`, `SetGuideAwayInside`, `PartyChat` (navegación y guías), `FactionName`, `AITranslation`, `stage`;
- `motor/Alfa/Base/Puente.lua` (12, del coordinador: es el puente).

Para que la meta «núcleo de `motor/` = 0» se pueda medir, propongo al coordinador sumar a `PARTES` de `tools/sin_polestar.py`: `T/L/LC/EN/Reemplazo*/TituloDeGuia/FORMAS_TITULO` → «Propio de Alfa» (no cuenta), `Gamepad/UIParent/AITranslation/stage` → Interfaz, `Transit/Timed/RoutePlan/Party/GuideShown/NewQuests/SetGuideAwayInside/PartyChat` → Navegación o Motor de guías, `FactionName` → Compatibilidad, y no contar `Base/Puente.lua`. No lo toqué (no es mi archivo). No corrí `--aceptar`.

## Mejoras

- **O24** (`Nav/Alerts.lua`, `Rares/Toast.lua`): la línea de tiempo (`W.SetProgress`) y la huella solo se mueven cuando cambia el píxel (en la tarjeta de raros, también si cambia su ancho). `banner.lastPixel` / `f.psPixel, f.psAncho` se limpian al mostrar.
- **C49** (`Nav/Arrow.lua`): `Arrow.NuevaVelocidad(antes, desde, dist, elapsed)` → velocidad acotada a ±`Arrow.CIERRE_TOPE` (40 yd/s); salto (más de 40 yd/s × paso + `CIERRE_SALTO` = 20 yd, o un paso de más de `CIERRE_PAUSA` = 1 s) → 0 y empieza de nuevo. Además `PLAYER_ENTERING_WORLD` y `PLAYER_CONTROL_GAINED` (bajar del grifo) reinician `lastDist/closeSpeed`. `Arrow.VelocidadCierre()` para el banco.
- **U27** (`UI/Options.lua`, `O.MenuItems`): después de «Avisos», «30 min de calma» (`N.Calma("30")`) o, con la calma puesta, «Quitar la calma» (`N.Calma("no")`). Con el `/dnd` del juego no sale ninguno (esa calma se quita en el chat). Usé los textos que ya existían en el núcleo (`"30 min de calma"`, `"Quitar la calma"`, ya traducidos en los 7 idiomas); solo agregué su inglés a `motor/Alfa/Interfaz/Textos.lua` (`ns.T` lo lee en inglés). El plan decía «Calma 30 min»: si se quiere ese texto, es otra clave nueva con sus 7 traducciones.

## Pruebas

- `tools/banco/prueba_147_motor.lua` (O24 aviso y tarjeta, C49, U27): pasa con `dist-f`; `tools/falla_antes.py prueba_147_motor.lua`: **sí falla con HEAD** en los 4 pasos (100 movidas de la huella en 100 cuadros, sin `Arrow.NuevaVelocidad`, sin «30 min de calma» en el menú).
- Verdes con `dist-f`: build, `revisar.py` (los 9 errores son de `Alfa_Rutas`, paquete A), `humo.py` (0 errores; 2 avisos de `Alfa_Nucleo/Momentos.lua`: `GetServerTime` es un comodín en humo), `textos.py estado`, `prueba_124`, `prueba_125`, `prueba_132_menu`, `prueba_139_flecha`, `prueba_139_interfaz`, `prueba_140_dia`, `prueba_140_interfaz`, `prueba_141_raton/mover/viaje`, `prueba_147_base`, `prueba_botones`, `prueba_letras`, `prueba_ajustes`.
- Lo que falla en `prueba.py` ahora es de otros paquetes en curso (fábrica de `rutas.*`, sonidos del corte de Combate, migración 3 de Bienvenida, social de Manada, escenarios de Rutas, «Lo nuevo» de la 1.4.7, mapa del botín); nada toca `motor/Alfa`.

## Revisar en el juego

- El aviso del barco y la tarjeta de raros: la línea y la huella siguen bajando suaves.
- La flecha: el estimado de tiempo tras la piedra, un portal o al bajar del grifo empieza en el estimado «a tu paso» y no da cifras raras; corriendo, el estimado no salta.
- Menú de Alfa (clic derecho al lobo del minimapa, Esc → Alfa): «30 min de calma» / «Quitar la calma».
- Cualquier cosa de la ventana de guía, Picker, Lookup, Mazmorras, Bienvenida y Novedades (migración mecánica de 544 llamadas: mismo comportamiento esperado).
