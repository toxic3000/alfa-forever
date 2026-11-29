# 1.4.5 — área opt (mejoras 15 y 16 del PLAN-1.4.4)

Prueba: `tools/banco/prueba_145_opt.lua` (7 pasos, 0 errores con `dist-opt`). Con el código de HEAD (v1.4.4) falla en 5 puntos (ver «Números»).
Nada nuevo en el motor de Polestar: **ningún parche nuevo en `tools/parches.py`** y ninguna atadura nueva a Polestar. Todo es código propio: `src/Alfa_Rutas/Rastreador.lua`, `motor/Alfa/Nav/Arrow.lua` (flecha propia), `src/Alfa_Nucleo/Momentos.lua`. `Reloj.lua` y `Entrada.lua` quedaron como estaban (ver «Lo que no»).

## Cómo medí
- `tools/perfil.py --veces 3` contra un build de HEAD y contra `dist-opt`.
- La escena nueva entra **a tiempo real**: cambia `C_Timer` del banco (que corre todo al instante) por uno que espera la hora de cada temporizador, y mueve el reloj de Alfa al paso (`BANCO_RELOJ_REAL`), 10 s en cuadros de 0,05 s con tandas de `QUEST_LOG_UPDATE`/`BAG_UPDATE_DELAYED` como al entrar de verdad.
- La basura de los marcos simulados (todo método de `Frame` del mock: `SetPoint`, `SetVertexColor`, `GetStringWidth`…, que en el juego son de C y no dejan basura de Lua) se cuenta aparte envolviendo esos métodos; los `OnUpdate` se llaman directos (el `FIRE` del banco hace basura propia).
- Con un perfilador de asignaciones (`debug.sethook` por instrucción) encontré qué líneas de Alfa dejaban la basura de la flecha: las tablas y la función nueva de «¿hay una ventana debajo?» cuatro veces por segundo.

## (a) Lo hecho

### 15 — Entrar más rápido: el rastreador se pinta una vez al entrar
- Antes, en 10 s de entrada se pintaba **10 veces**: al mostrarse (OnShow) y otra vez en el acto; cada `ApplyVisibility` del motor (3 veces, dos en el mismo cuadro de PLAYER_LOGIN) repintaba aunque ya estuviera a la vista; el tema del bando (1 s después) repintaba sin juntarse; y cada tanda del diario y las bolsas.
- Ahora: `pedidoVentana` pinta solo al mostrarse (el OnShow; si el OnShow no llega, p. ej. con la interfaz oculta, pinta igual); ya a la vista, lo junta con lo demás (`luego`). `K.AlRepintar` usa `luego`. Y durante la carga (`N.Cargando()`, nuevo en Momentos: la pantalla de carga y sus 3 s de calma, también al entrar) lo que cambie se junta en **una sola pintada** al terminar (`pintarTanda` se reprograma cada 0,25 s mientras carga).
- Archivos: `src/Alfa_Rutas/Rastreador.lua` (`luego`, `pintarTanda`, `pedidoVentana`, OnShow, `K.AlRepintar`), `src/Alfa_Nucleo/Momentos.lua` (`N.Cargando`).
- CHANGELOG ES: Entrar al juego es más ligero: el rastreador se pinta una vez al aparecer y lo que llega mientras carga se junta en un solo repaso.
- CHANGELOG EN: Logging in is lighter: the tracker draws once when it appears, and whatever arrives while loading is gathered into a single refresh.

### 16 — Menos basura por minuto en la flecha y el rastreador
- **Flecha, «¿hay una ventana de Alfa debajo?»** (4 veces por segundo): sin tablas ni funciones nuevas (la misma caja `mia`, la lista de textos fija, `mirar` en lugar de una función por vistazo). La placa oscura debajo del texto solo se vuelve a acomodar (`ClearAllPoints/SetPoint/SetWidth`) si cambió lo que tapa; el tema la olvida (`Arrow.OlvidarRespaldo`).
- **Flecha, el color** (20 veces por segundo): `applyColor` ya no tiñe 6 texturas si el color es el mismo de la última vez (lejos de la meta, siempre). Lo olvidan el tema, los ajustes y el estilo (`Arrow.OlvidarTinte`). Menos llamadas al juego por cuadro (en el banco, la mitad de la basura simulada).
- **Rastreador, la línea de la flecha** (cada segundo): parado o con la misma cuenta ya no se vuelve a escribir ni a medir (`fl.alfaCompleto/alfaDist/alfaTiempo`); el tiempo se calcula una vez (antes `Rs.Tiempo` dos veces).
- **Momentos**: la cola, mientras algo espera (una pelea larga), se asomaba 4 veces por segundo armando dos listas nuevas; ahora reusa las mismas (con guardia si una vuelta llama a otra).
- Archivos: `motor/Alfa/Nav/Arrow.lua`, `src/Alfa_Rutas/Rastreador.lua`, `src/Alfa_Nucleo/Momentos.lua`.
- CHANGELOG ES: La flecha y el rastreador trabajan menos mientras caminas: casi no dejan basura y la flecha ya no se vuelve a pintar del mismo color veinte veces por segundo.
- CHANGELOG EN: The arrow and the tracker do less work while you walk: they leave almost no garbage, and the arrow no longer repaints the same colour twenty times a second.

### /alfa confirmar
Punto nuevo `rutas.ligeros` («La flecha y el rastreador, más ligeros») al final de `Rastreador.lua`. Textos: `M.EN` al final de `src/Alfa_Rutas/Textos.lua` y `textos/<loc>/Alfa_1.4.5-opt.json` (7 idiomas).

## Números (banco)

| | HEAD (1.4.4) | ahora |
|---|---|---|
| pintadas del rastreador en 10 s de entrada (escena) | 10 (12 ms) | 2 (2–4 ms) |
| flecha caminando 1 min, basura de Alfa | 157 KB | 16 KB |
| — de eso, «ventana debajo» (240 vistazos) | 150 KB | 0 |
| flecha caminando 1 min, basura del banco (llamadas al juego) | 1494 KB | 744 KB |
| rastreador 1 min caminando / parado (basura de Alfa) | 5,9 / 0 KB | 5,9 / 0 KB |
| rastreador 1 min parado, medidas de texto (banco) | 8,4 KB | 0 |
| cola de momentos 1 min esperando | 48,8 KB | 0 |
| `perfil.py` ENTRAR (mediana de 3) | 93,5 ms | 89,6 ms |
| `perfil.py` COMBATE (mediana) | 13,6 ms | 10,3 ms |

(La primera corrida, con `FIRE` del banco, daba 382 KB para la flecha: 225 KB eran del propio `FIRE`. Los 16 KB que quedan son los textos de la distancia que sí cambian.)

Topes de la escena: 3 pintadas, 60 KB/min la flecha, 2 KB/min la ventana debajo, 8 KB/min la línea del rastreador, parado ≤ 1/10 de caminando, 4 KB/min la cola de momentos.

Regresión: 50 escenas (prueba.lua, rutas 127–143, 133_*, 137–141 de flecha/avisos/momentos, prueba_botones, prueba_letras, prueba_143_opt…) con `dist-opt`: 0 errores. `revisar.py`: sin errores. `humo.py`: 0 errores.

## (b) Lo que no se pudo / no hice
- **Entrar en 45 ms:** lo grande sigue siendo del motor (Init OnEvent, `Engine` 18 ms, `Tracker` 12 ms, `Data` 6 ms, `Theme` 6 ms, guías de la facción). Diferir el Tracker o partir los datos por continente exige parches al motor (prohibido en esta versión) o tocar `ns.*`: queda para la salida de Polestar (`docs/PLAN-SIN-POLESTAR.md`).
- **Reloj.lua:** cada `N.Una/N.Cada` arma una tabla nueva (~160 por minuto en el banco, ~24 KB/min). Reusarla rompe dos cosas: `N.Ticker` reconoce su tarea por la tabla (`IsCancelled`) y una tarea que se vuelve a anotar a sí misma mientras corre quedaría borrada. No vale el riesgo por esa basura.
- **Entrada.lua:** no tiene trabajo por cuadro ni al entrar que valga la pena.
- `Arrow.lua` quedó **justo en el tope de 200 locales** del bloque principal: por eso el estado nuevo va en tablas (`Arrow.tinte`, `mia[5..7]`, `mia.textos`, `respaldo.alfa*`).

## (c) Para CLAUDE.md
- **1.4.5 (opt):** `N.Cargando()` (Momentos.lua): la pantalla de carga y sus 3 s de calma (también al entrar); el rastreador junta ahí sus pintadas (`pintarTanda` en Rastreador.lua) y solo pinta al mostrarse por su OnShow; `K.AlRepintar` y los pedidos de GUIDE_FRAME ya a la vista van por `luego`. Flecha: `applyColor` no repinta el mismo color (`Arrow.OlvidarTinte()` al cambiar tema/ajustes/estilo), «ventana debajo» sin basura (`mia`, `mirar`), placa oscura solo si cambia (`Arrow.OlvidarRespaldo`). **`motor/Alfa/Nav/Arrow.lua` está en el tope de 200 locales**: estado nuevo en tablas. Prueba `prueba_145_opt.lua`: entra a tiempo real (C_Timer que espera su hora) y separa la basura del mock (métodos de `Frame` envueltos); llama los `OnUpdate` directo, no con `FIRE`.

## (d) Para probar en el juego
1. Entrar con una guía puesta y `/reload`: el rastreador sale al instante y su cuenta queda bien a los ~3 s; matar un bicho de misión la actualiza al momento.
2. Entrar y salir de una mazmorra: tras la pantalla de carga el rastreador se pone al día en unos 3 s.
3. Caminar hacia la flecha: cambia de color suave al acercarte; cambia el color de la flecha en Ajustes y el tema/estilo: se ve el nuevo al momento.
4. Abrir las bolsas debajo de la flecha: sube encima con su placa oscura y vuelve a su capa al cerrarlas.
5. `/alfa confirmar` → «La flecha y el rastreador, más ligeros».
