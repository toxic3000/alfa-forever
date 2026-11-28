# 1.4.3 — área opt (optimización medible)

Prueba: `tools/banco/prueba_143_opt.lua` (5 pasos, 0 errores con `dist-opt`; con el código de antes falla en 3 pasos). Sin textos nuevos para el jugador.

## Cómo medí (antes de tocar nada)
- `tools/perfil.py` (dist-opt): ENTRAR 101,7 ms; lo propio más grande era `OnLogin Engine.lua` (23,2 ms). La carga de `Alfa_esMX` (22,6 ms en `Locale.lua`) es casi toda E/S y compilación del banco: medí la compilación aparte (Interface 1,7 + Names 2,5 + Texts 3,0 ms) y no vale la pena partirla.
- Un muestreador (`debug.sethook` cada 200 instrucciones, en mi scratchpad) sobre la entrada: **`Engine.GetStepView` era el 11 % de todo**, llamada desde la ventana de guía, `QoL.CurrentStep` (Space, Buttons, BagGlow), RoutePlan, Layers, Rutas (Grupo, Entrega, Rastreador)…
- Conteo: al entrar **58 vistas para 6 pasos distintos**; en un minuto de juego **303 para 121**. Cada vista cuesta ~0,2 ms y ~5 KB de basura en el banco.
- Descartado: la basura de la intro (5,4 MB en 5 s), de la flecha y del minimapa de Recolección es sobre todo de los marcos simulados del banco (`SetPoint` del mock crea tablas); en el juego no es basura de Lua. `ns.Get` (8132 llamadas al entrar) sale caro en el banco porque el banco reemplaza `type`.

## (a) Lo hecho

### La vista de cada paso, una sola vez por cuadro
- **Qué:** `Engine.GetStepView(i)` guarda su vista y se la da a quien la pida en el **mismo cuadro** (`GetTime`), con la **misma guía**, la **misma evaluación** (`generation`) y la **misma época** (`ns.epocaVista`). La época sube: con cada evento del juego que reparte el motor (antes de los manejadores; el motor se registra primero), con cada `ns.Fire`, con el vigía de llegada del motor (`checkArrival`) y antes y después de cada función de `Engine` que puede cambiar algo (se envuelven al final de Engine.lua todas menos `Get*`, `Is*`, `Step*` y la lista `LEEN` de las que solo leen; revisé cada una). La vista es de solo lectura (busqué que nadie la cambie; igual que `N.VistaPaso` desde la 1.3.9).
- Probé primero una época que subía con cada manejador, cada reloj y cada OnUpdate: casi no compartía (10 de 58 al entrar); por eso no sube con `ns.Safe` ni con `N.Cada` (solo leen; lo que cambia la guía pasa por la API de Engine o por una evaluación). Peor caso: una vista de hace un instante dura hasta el fin de ese cuadro, y la evaluación que el motor ya pidió la corrige.
- `Engine.GetMemoVistas()` → aciertos, armadas; `Engine.MemoVistas(false)` la apaga (pruebas).
- Archivos: `tools/parches.py` (bloque nuevo «1.4.3 (optimización)»: 4 parches en `Alfa/Core/Init.lua` y `Alfa/Core/Engine.lua` y un `AGREGADOS` al final de Engine.lua, dentro de una función porque el bloque principal ya va en 200 locales). `src/Alfa_Nucleo/Reloj.lua` quedó como estaba (probé una época ahí y la quité).
- **Números (banco):**

| | antes | después |
|---|---|---|
| vistas armadas al entrar | 58 | 23 (35 compartidas) |
| vistas armadas en 1 min de juego | 302 | 120 (180 compartidas) |
| ese minuto: tiempo / basura | 198 ms / 8073 KB | 177 ms / 6965 KB (−1,1 MB por minuto) |
| `OnLogin Engine.lua` (perfil.py) | 23,2 ms | 14,8 ms |
| ENTRAR (perfil.py, mediana de 3) | 101,7 ms (1 corrida) | 93,5 ms |
| combate: 30 cuadros con 3 lectores | 90 | 33 |

- **Topes en la escena** (falla si se pasan): 30 vistas al entrar, 160 por minuto, 60 en el combate de prueba.
- **Regresión:** corrí 65 escenas (prueba.lua, 118, 121, 122, 127–129 rutas, 133_*, 134, 135_*, 137 rutas/nivel/planes, 139_*, 140_*, 141_*, 142_*, 143_rutas) con la memoria prendida y con la memoria apagada: salida idéntica, 0 errores en las dos. `humo.py`: 0 errores. `revisar.py`: 1 error que no es mío (`Alfa_Mazmorras/MapaDentro.lua:299`, ícono «ic-listo», del coordinador).
- CHANGELOG: «Alfa trabaja menos mientras sigues una guía: cada paso se prepara una sola vez y lo comparten la ventana, el rastreador, la flecha y los botones. Entrar es un poco más rápido y el juego va más ligero.» / «Alfa does less work while you follow a guide: each step is prepared once and shared by the window, the tracker, the arrow and the buttons. Logging in is a bit faster and the game runs lighter.»

## (b) Lo que no se pudo / no hice
- **Plan 11 (entrar de ~58 a 45 ms):** no llegué al número; lo que queda grande al entrar es del motor y de los datos (Tracker 13 ms, Data 7 ms, Theme 7 ms, las guías de la facción ~12 ms al ejecutar). Diferir los textos de las guías por idioma (`Alfa_esMX/Texts.lua`) no ahorra: las guías registradas ponen su título en español al entrar y la compilación es ~3 ms.
- No toqué Recolección, Intro ni la flecha: su basura en el banco viene de los marcos simulados.

## (c) Para CLAUDE.md
- **1.4.3 (opt):** `Engine.GetStepView` guarda la vista por cuadro (`GetTime`), guía, `generation` y `ns.epocaVista` (tools/parches.py, «1.4.3 (optimización)»). La época sube con cada evento que reparte el motor, cada `ns.Fire`, `checkArrival` y cada función de Engine que cambia algo (envueltas al final de Engine.lua salvo `Get*/Is*/Step*` y `LEEN`). La vista es de solo lectura: no le escribas campos. Una función nueva de Engine que solo lee va en `LEEN` (si no, solo cuesta compartir menos). `Engine.GetMemoVistas()` / `Engine.MemoVistas(false)`. Prueba `prueba_143_opt.lua` (topes de vistas armadas). Banco: la basura de OnUpdate con marcos que se mueven (intro, flecha, pines) es en gran parte del mock (`SetPoint`), no del juego.

## (d) Para probar en el juego
1. Seguir una guía 10 minutos (matar, recoger, entregar): los números de las metas, las marcas a mano, «Omitir» y la flecha cambian al momento como antes.
2. Marcar y desmarcar una meta en la ventana de guía: se ve al instante.
3. `/alfa rendimiento` con una guía puesta: el motor (Alfa) debería ir algo más bajo que en la 1.4.2.
