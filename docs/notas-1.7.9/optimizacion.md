# 1.7.9, equipo «optimizacion» (ronda 1)

Mejoras 15, 16, 18, 19, 21, 22, 23, 24 y 25 de `docs/notas-1.7.9/mejoras.json`. Cada prueba nueva falla con HEAD
(46e74128, `tools/falla_antes.py`) y pasa ahora. Todas se corren con `ALFA_DIST=dist-179-optimizacion python -I tools/escena.py <prueba>`.

## 15. Tu plan no traba el juego mientras caminas a una meta

**Qué cambió.**
- `src/Alfa_Rutas/Planes.lua`:
  - `Pl.Revisar` compara la firma del estado sin los números (`Pl.FirmaTexto`). Cuando solo cambia la distancia, avisa `PLAN_DISTANCIA` (meta y texto) y ya no avisa `PLAN_AVANCE`, que rehacía el recuadro y las páginas.
  - La búsqueda del lugar de un servicio (posadero, banquero...) va por partes con `Pl.BuscarServicio`, que usa `Ce.LugarPorPartes`, nuevo en `src/Alfa_Rutas/Cerca.lua` y corre sobre `M.Tareas`.
  - Esa búsqueda se repite solo al cambiar de zona; antes era cada 30 s y de un jalón.
- `src/Alfa_Rutas/Rastreador.lua`: con `PLAN_DISTANCIA` solo se reescribe el texto del renglón del plan.

**Prueba.** `tools/banco/prueba_179_optimizacion_planes.lua`:
- caminando, 40 revisiones dan ≤ 2 `PLAN_AVANCE` y ≥ 30 `PLAN_DISTANCIA`;
- un servicio sin lugar se busca 0 veces de un jalón y 1 vez por partes.

Con HEAD salen 40 avisos de avance y 6 búsquedas de un jalón. Siguen bien `prueba_150/155/1511/137e_planes`, `prueba_178_cerca`, `prueba_170_recuadro` y `prueba_158_planificador`.

**En el juego.**
- Camina a una meta del plan («Ir al posadero») con `/alfa rendimiento` abierto: «tarea rutas.planes» no debe salir entre los tirones.
- En pantalla, la distancia del renglón del plan baja sola, sin parpadeo del recuadro.

## 16. Que todo no despierte a la vez en el segundo 30

**Qué cambió.**
- `src/Alfa_Nucleo/Reloj.lua`: `N.Tarea.Libre()` (nadie gastó aún en este cuadro) y `N.Tarea.Gastar(t0, nombre)` (anota lo gastado fuera de `Abrir/Cerrar`).
- `src/Alfa_Nucleo/Medidas.lua`, `M.EnCuadroSolo`: la cuenta de memoria de los 30 s y la muestra cada 5 min esperan un cuadro en el que nadie haya gastado (hasta 30 cuadros). Después marcan el cuadro como gastado para que la flecha y lo demás esperen al siguiente.
- `src/Alfa_Mundo/Mundo.lua`: la sugerencia de mapas pasa de 30 s a 41 s.

**Prueba.** `prueba_179_optimizacion_medidas.lua` (pasos 16a y 16b): con la flecha gastando en los cuadros de 29,9 a 30,3 s, la cuenta cae en un cuadro libre y deja `Queda()` en 0. Con HEAD caía encima.

**Límite real.** Contar la memoria cuesta 22-30 ms por sí sola (lo hace el juego, `UpdateAddOnMemoryUsage`). Por eso el KPI de «< 20 ms a los 30 s» no se puede cumplir en ese cuadro. Lo que sí se cumple es un solo trabajo pesado por cuadro.

**En el juego.** En `/alfa rendimiento`, los tirones de los 30 s deben salir solos («contar la memoria»), sin «Buscador.lua:658» ni un paquete de Senderos en el mismo cuadro.

## 18. Saber qué parte de Alfa hace la basura que traba

**Qué cambió.** Los embudos anotan los KB que aparta cada clave, con `B.AlApartar`, que pone `Medidas.lua`:
- el reloj de `N.Cada`/`N.Una` (`Reloj.lua`, `correr`);
- los oyentes de `N.Evento` (`motor/Alfa/Base/Eventos.lua`);
- los temporizadores (`B.Medido`, `motor/Alfa/Base/Tiempos.lua`);
- los scripts medidos de la mejora 25.

Además:
- `M.Apartado(n)` da las peores claves;
- `/alfa rendimiento` muestra una línea nueva, «Lo que más memoria apartó en esta sesión: …»;
- al salir se guardan las 5 primeras en `AlfaNucleoDB.medidas` (`aparta`).

**Prueba.** `prueba_179_optimizacion_medidas.lua` (paso 18/25): una tarea, un oyente y un OnUpdate que apartan memoria salen en `M.Apartado` y en el texto. Con HEAD no existía.

**Pendiente.** «Arreglar la primera» necesita la lista de una sesión de verdad: el banco no aparta como el juego. Queda **parcial**.

**En el juego.** Tras una hora de juego, `/alfa rendimiento` debe mostrar la línea nueva con las 5 claves. Pásanos esa línea.

## 19. Preparar la ventana sin el tirón de los 21 segundos

**Qué medí.** `tools/banco/analisis179_prearmado.lua` prearma cada página con el reloj de la máquina y busca el tramo más largo sin respiro.
- «Cómo voy» (`dia`) armaba el plan de tu hora (`Alfa_Inicio/Tiempo.lua`, `T.Armar`) de un jalón. Ese plan incluye tus misiones listas, las de la zona y la mazmorra de tu nivel.
- Además lo armaba dos veces en el mismo cuadro: otra vez para «Para ti» (`ParaTi.lua`, plan de 30 min).
- Bolsas armaba su estado y sus tarjetas juntas.

**Qué cambió.**
- `Tiempo.lua`:
  - `N.Respiro` entre parte y parte, y la mazmorra en su propio cuadro (`N.OtroCuadro`);
  - lo de la zona y la mazmorra se recuerda 3 s (`memoArmar`), así el segundo plan no repite la búsqueda.
- `src/Alfa_Bolsas/Pagina.lua`: respiros entre el estado y las tarjetas.

Medido en el banco, «Cómo voy» bajó de 27 a 14-15 ms en su peor cuadro y Bolsas de 24 a 12-15 ms.

**Prueba.** `tools/banco/prueba_179_optimizacion_prearmado.lua` hace el caso «prearmado»: cada página prearmada con un tope de 25 ms por cuadro, y el plan de una hora con el costo del juego. Da 15,5 ms; con HEAD, 30,5 ms. Siguen bien `prueba_172_paginas`, `prueba_142_portada`, `prueba_129_inicio`, `prueba_132/133_hoy`, `prueba_130/131_bolsas`.

**En el juego.** A los 21 s de entrar no debe salir el tirón de «Pedazos.lua:108» de 49-58 ms. En pantalla no cambia nada.

## 21. Enciclopedia: cada paso de fondo dice su nombre y cede

**Qué cambió.**
- `src/Alfa_Enciclopedia/Base.lua`: la cola mide cada paso. Si el cuadro pasa de `M.PASO_LARGO` (8 ms), lo cierra con el nombre de la tarea: `N.Tarea.Cerrar(t0, "Alfa_Enciclopedia «origenes»")` sale en `/alfa rendimiento` como «fondo Alfa_Enciclopedia «…»», en vez de «Base.lua:157». Lo más largo de cada tarea queda en `M.pasosLargos`.
- `Origen.lua`: el armado de los orígenes de los objetos cede cada 8 objetos; antes eran 40 de un jalón.
- `Indices.lua` ya cedía en sus pasos: no se tocó.

**Prueba.** `prueba_179_optimizacion_enciclopedia.lua`:
- un paso de 20 ms dice su tarea;
- uno de 1 ms no se anota;
- los orígenes van a ≤ 16 por cuadro (dan 8).

Con HEAD salía «fondo ?» y 40 por cuadro. Siguen bien `prueba_178_enciclopedia_fondo`, `prueba_178_globo_origen`, `prueba_138/171_enciclopedia`, `prueba_178_memoria_enciclopedia`, `prueba_150_enciclopedia_abrir`.

**Análisis.** `analisis179_enciclopedia.lua` muestra que en el banco ningún paso pasa de 8,2 ms. El de 74 ms del juego dirá ahora su nombre.

**En el juego.** Si «Buscar en la Enciclopedia» en un jefe traba, `/alfa rendimiento` dirá qué tarea fue. Pásanos ese nombre.

## 22. Entrar a una mazmorra sin el tirón de la brújula

**Qué cambió.** En `src/Alfa_Mazmorras/Brujula.lua`, `Bj.Pintar` hace la primera pintura de cada entrada en tres cuadros:
1. arma la placa (escondida);
2. lee el plano y la sala;
3. pinta y la muestra.

Las siguientes pinturas (cada 2 s, al caer un jefe, con tus misiones) siguen en un cuadro. Al salir se olvida, así que al volver a entrar se parte otra vez.

El «recordar lo leído del plano por mazmorra» ya existía: `Md.PlanoPropio` y `Md.PlanoJuego` guardan el plano por mazmorra desde la 1.5.7 y la 1.7.8. No se tocó `MapaDentro.lua`.

**Prueba.** `prueba_179_optimizacion_brujula.lua`: armar en el cuadro 1, leer en el 2 y mostrar en el 3; repintar va en uno; al volver a entrar se parte otra vez. Con HEAD todo iba en el mismo cuadro.

`prueba_148_d_mazmorras.lua` llamaba `Bj.Pintar()` y esperaba la placa al instante. Le agregué `RUN_TIMERS(3)`, una línea.

Siguen bien `prueba_143/145_mapa`, `prueba_147_mazmorras_combate`, `prueba_156_forever`, `prueba_157_mazmorras/plano`, `prueba_178_mapa_mazmorra/plano_lugar/plano_real`.

**En el juego.**
- La brújula sale unos cuadros después de entrar; no se nota.
- En `/alfa rendimiento`, entrar a una mazmorra no debe dar 78-80 ms.
- En el banco la brújula cuesta menos de 1 ms: el KPI de 50-55 → < 12 ms solo se ve en el juego.

## 23. El botín de la mazmorra carga bajo la pantalla de carga

**Qué cambió.** `src/Alfa_Nucleo/DatosBotin.lua` agrega `AD.BotinAlEntrar()` en `PLAYER_ENTERING_WORLD`. Dentro de una mazmorra o banda, carga `Alfa_Datos_Botin` mientras sigue la pantalla de carga (`N.PantallaDeCarga()`), con tres condiciones:
- el plano con enemigos está prendido (`mazmorras.planoEnemigos`);
- no estás en pelea;
- no se intentó ya.

Afuera nada cambia: el paquete lo pide quien lo necesita, al momento. La Enciclopedia y el jefe necesitan los datos en ese mismo clic, así que una cola los dejaría vacíos.

**Prueba.** `prueba_179_optimizacion_botin.lua`:
- afuera no se carga solo;
- sin enemigos, en pelea o con la pantalla quitada tampoco;
- al entrar se carga con la pantalla puesta.

Con HEAD no existía. Siguen bien `prueba_170_botin_datos`, `cuadro/ficha_criatura`, `ficha_jefe`, `dia`, `en_pelea`, `hacer_oro` y `plano`.

**En el juego.** Dentro de una mazmorra hay unos MB más (el botín cargado). En `/alfa rendimiento` no debe salir «paquete Alfa_Datos_Botin» como tirón.

## 24. Abrir el banco sin trabarse

**Qué cambió.** En `src/Alfa_Bolsas/Ventana.lua`:
- La ventana del banco en vivo ya no lee ni pinta en su `OnShow`, que corría dentro del oyente de `BANKFRAME_OPENED`. Empieza en el cuadro siguiente.
- Lee `V.BANCO_POR_CUADRO` (2) contenedores por cuadro; acomoda y pinta cuando los tiene todos.
- El segundo oyente de `BANKFRAME_OPENED` ya no repite `todo()` si la ventana se acaba de abrir.
- Si cierras a medias, se corta: el `OnUpdate` se quita al esconderse.

**Medido.** `analisis179_banco.lua`, con dos pestañas de 98: el evento bajó de 18,8 a 8-9,5 ms la primera vez (ahí se crean las ventanas) y de 7,3 a 1,6-1,9 ms después.

**Prueba.** `prueba_179_optimizacion_banco.lua`, con tres pestañas llenas:
- el oyente lee 0 casillas;
- ningún cuadro lee todo;
- al final se lee y se pinta todo;
- al cerrar a medias se corta.

Con HEAD el oyente leía las 294. Siguen bien `prueba_130/131/140/143/157_bolsas`, `prueba_148/149_d_bolsas`, `prueba_150_bolsas_*`, `prueba_159_banco` y `prueba_177_chat_banco`.

**En el juego.** Al abrir el banco, las casillas salen en 2-3 cuadros: se ve un instante vacío o con lo de la visita anterior. Con `/alfa rendimiento`, «BANKFRAME_OPENED» no debe dar 35 ms.

## 25. Que cada tirón diga de dónde vino

**Qué cambió.**
- `motor/Alfa/Base/Eventos.lua` tiene dos funciones nuevas que miden tiempo y memoria y anotan la causa si pasa de 6 ms:
  - `N.Medir(fn, que)` envuelve un script;
  - `N.Script(marco, script, fn, que)` es el `SetScript` medido.
- `que` sale solo de la pila: «OnUpdate Mod/archivo.lua:línea».
- Usan `N.Script` o `N.Medir`:
  - `Kit/Ventanas.lua`, `MapaDentro.lua`, `Brujula.lua`, `DatosBotin.lua`;
  - `Bolsas/Ventana.lua` (las casillas) y `Rastreador.lua` (mover el recuadro);
  - en `Nucleo/Eventos.lua`: `DeUnidad`, prefijos y `N.Pesado`.

**Guardián.** `tools/trampas.py --sueltos` tiene la categoría «scripts»: `SetScript`/`HookScript` de `OnUpdate`/`OnEvent` sin medir. Su marca es 72 en `tools/trampas.json`, y solo falla con los nuevos.

**Prueba.** `prueba_179_optimizacion_medidas.lua`: un OnUpdate puesto con `N.Script` sale con su causa y su memoria.

**En el juego.** Los tirones de `/alfa rendimiento` deben salir con causa; si alguno sale sin ella, pásanos la línea.

---

# Ronda 2: mejoras 17, 20 y 26

Las tres pruebas nuevas fallan con HEAD (46e74128, `tools/falla_antes.py`) y pasan ahora.

## 17. Que medir la memoria no cueste un tirón

**Qué cambió.** En `src/Alfa_Nucleo/Medidas.lua`:
- La memoria **por addon** (`UpdateAddOnMemoryUsage`, 22-30 ms en el juego) ya no se cuenta jugando. Se cuenta:
  - bajo la pantalla de carga de la entrada o de un /reload (`PLAYER_ENTERING_WORLD` con `inicial` o `recarga`): ahí quedan `mem` y `memA`;
  - en las pantallas de carga a media sesión, como antes;
  - al salir, como antes;
  - y cuando escribes `/alfa rendimiento`.
- Jugando, cada 5 min fuera de pelea, solo el total barato de **todos** los addons (`collectgarbage("count")`, no recorre nada). Va aparte, en `serieL` (`"min;KB"`), porque incluye otros addons. Tope de 48 puntos: si hay más, se queda uno de cada dos y el último.
- Funciones nuevas: `M.MuestraLigera()` y `M.SerieL(e)`.
- `/alfa rendimiento` dice «la memoria de todos tus addons en la sesión: …».
- Se quitaron `CADA` (10 min) y `BARATA`: esa muestra no corría nunca.

`tools/leer_juego.py` dice cuántos puntos hay y de cuánto a cuánto fue, en la sesión más larga.

**Cambia el significado de `mem`.** Antes era la memoria a los 30 s; ahora es bajo la pantalla de carga de la entrada, antes de que carguen los paquetes a pedido. La base limpia para comparar sigue siendo `memL`.

**Prueba.** `prueba_179_optimizacion_memoria.lua` (pasos 17): una hora jugando da 0 cuentas caras y 13 puntos baratos; en pelea no anota nada; una pantalla de carga sí cuenta por addon. Con HEAD se contaba a los 30 s y había 0 puntos.

Ajusté tres pruebas que pedían la cuenta cara a los 30 s:
- `prueba_157_memoria` (H5) y `prueba_161_medidas`: ahora disparan la pantalla de carga de la entrada y piden ≥ 2 puntos por addon, más los baratos;
- `prueba_179_optimizacion_medidas`, paso 16: ahora revisa que jugando no haya cuenta cara.

Siguen bien `prueba_156_calidad` y `prueba_179_memoria_secretos`.

**En el juego.** Tras una sesión de más de una hora, `/alfa rendimiento` debe enseñar la línea «la memoria de todos tus addons» con 12 puntos o más (salen hasta 8). Entre los tirones ya no debe salir «contar la memoria».

## 20. Abrir Alfa al instante

**Qué medí.** Tu juego guardó 2 tirones de 55-60 ms al tocar la ventana de Alfa, los 2 sin causa (`leer_juego.py` ya lo dice). Nadie medía lo que corre fuera del armado por partes: el armazón, mostrar la ventana, la barra y el título, el pie, el índice del buscador y los avisos de la página.

**Qué cambió.** En `motor/Alfa/UI/Options.lua`:
- **Fases medidas.** `mostrarVentana` y `O.Select` miden cada fase: armazón, mostrar la ventana, la página de antes, armar la página, barra y título, mostrar la página, el pie, fundido, índice del buscador, avisos de la página, y armar la página (o su primer pedazo, si sigue en el cuadro siguiente). La que tarda 6 ms o más se dice en `B.AlLento`, y el tirón sale con «ventana de Alfa barra y título «inicio»». `O.fases` guarda las de la última apertura.
- **Al cuadro siguiente, con un clic:**
  - los avisos de la página (`ALFA_PAGINA`: la primera vez en la página, el conteo de uso). Si en ese cuadro ya cambiaste de página, no se avisa;
  - el índice del buscador (`indexarFilas`). Quien busque antes lo junta primero (`filasDeIndice` → `indexarPendientes`), así el buscador nunca lee un índice a medias.
- **Se parte lo que pasa del tope.** Si antes de armar la página ya se gastó su tope (10 ms), la página empieza en el cuadro siguiente con `B.OtroCuadro`. La que ya estaba armada se ve desde ya.
- **Sin cambios** cuando la abre el código (`N.Abrir`, `N.Ventana`): todo queda listo al volver, como antes.

En `tools/leer_juego.py`:
- la página del clic (`pag`) sale en cada tirón;
- una línea nueva dice «Al abrir o tocar Alfa: N tirones, M sin causa».

**Medido en el banco** (reloj fijo por marco creado, como `prueba_172_paginas`):

| Caso | Antes | Ahora |
|---|---|---|
| Abrir Alfa la primera vez con un oyente de página de 18 ms | 29,5 ms | 11,5 ms |
| Cambiar a Bolsas | — | 11,9 ms |
| Con 14 ms al mostrar la ventana | — | 14,0 ms (la página, al siguiente) |

**Prueba.** `prueba_179_optimizacion_abrir.lua`:
- los avisos van al cuadro siguiente y dicen su causa;
- dos clics seguidos solo avisan la página que se queda;
- una fase lenta sale como causa y la página espera;
- buscar justo al abrir encuentra las filas.

Con HEAD falla en 3 pasos (29,5 ms; sin causa). Siguen bien `prueba_172_paginas`, `prueba_150_ventana`, `prueba_159_menu_ventana`, `prueba_136_ventana`, `prueba_140_ventana`, `prueba_148_bienvenida`, `prueba_132_ajustes`, `prueba_139_interfaz`, `prueba_171_primera_entrada`, `prueba_171/172_uso`, `prueba_179_interfaz_uso` y `prueba_179_optimizacion_prearmado`.

`prueba_172_buscador` falla, pero no por esto: el índice de ajustes de la página `mundo` está viejo (lo cambió otro equipo). Se arregla volviendo a correr `tools/indice_ajustes.py`.

**En pantalla.**
- La franja de «primera vez en esta página» sale un cuadro después de abrir: no se nota.
- Si abrir la ventana ya fue pesado, la página nueva sale un cuadro después: un instante con el cuerpo vacío. Una página que ya estaba armada se ve desde ya.

**En el juego.**
- Abre Alfa varias veces con `/alfa rendimiento` a la mano: los tirones al abrir deben salir con «ventana de Alfa …» y su fase. Pásanos esa línea: dirá qué partir después si alguno sigue pasando de 25 ms.
- Ojo: el armazón de la primera vez, si abres antes de los 20 s de entrar, no se parte (se arma solo a los 20 s, oculto).

## 26. Saber qué parte de Alfa tarda en cargar al entrar

**Qué cambió.**
- `motor/Alfa/Base/Ciclo.lua`: cada `ADDON_LOADED` antes de entrar (de cualquier addon, para no cobrarle a Alfa lo de otros que cargan en medio) cierra el tramo del que acaba de cargar. Queda en `B.medidas.cargas = { { nombre, ms }, ... }`.
  - Alfa se mide desde su primer archivo (`B.medidas.start`).
  - Alfa_Idioma carga antes que Alfa: se mide sola (`AlfaIdiomaMs`, dos líneas en `src/Alfa_Idioma/Idioma.lua`).
- `Medidas.lua`:
  - cada entrada guarda `cargaA = { [nombre corto] = ms }` y `recarga = true` si fue un /reload;
  - `M.LentosCarga(e, n)` da los n más lentos;
  - `/alfa rendimiento` dice «lo que más tardó en cargar: Guias 2400 ms · …» (con «(con /reload)» si lo fue). Si todo cargó en 0 ms, como en el banco, no lo dice.
- `leer_juego.py` junta las entradas sin /reload y con /reload por separado: cuántas, cuántos addons medidos, la carga de Alfa a la mitad y los tres que más tardan (promedio y máximo).

**Prueba.** `prueba_179_optimizacion_memoria.lua` (pasos 26):
- en el banco, Ciclo anotó **21 addons** de Alfa (Alfa_Idioma incluida);
- con tiempos puestos, salen los tres más lentos en orden y el /reload aparte;
- un paquete a pedido después de entrar no cuenta.

Con HEAD no existía. `tools/prueba_leer_juego.py` tiene 5 casos nuevos (17, 20 y 26): 66 de 66.

**En el juego.** Tras entrar (no con /reload), `/alfa rendimiento` debe decir qué tres addons de Alfa tardaron más. `leer_juego.py` lo junta por entrada. Si la carga vuelve a subir a 10 s, dirá cuál fue.

## Nota del banco: `prueba_150_carga_entrada`

Falla en el árbol de hoy también **sin** estos cambios: 78,5 MB y 1 148 ms contra un tope de 56,4 MB y 734 ms. Viene del trabajo de otros equipos de la 1.7.9: con HEAD daba 56,5 MB. Con estos cambios mide 79,8 MB.

`analisis179_optimizacion_muestra.lua` (la entrada de esa prueba, 200 s, con `BANCO_FIEL=1`) aísla lo de Medidas: +90 KB en 200 s. La cuenta bajo la pantalla de carga asigna 5 KB.

## Revisión #15: la distancia del plan, al día en sus páginas

Lo que dijo el revisor era cierto. Desde la mejora 15, si solo cambian las yardas, Planes avisa `PLAN_DISTANCIA` y no `PLAN_AVANCE`. Solo el recuadro lo escuchaba. El editor del plan (vista «plan», renglón «Ahora: A 230 yd») y la tarjeta de tu plan en «Ahora sigues» (página Planes) se quedaban con la primera distancia hasta llegar.

- `src/Alfa_Rutas/VistaPlanes.lua`: escucha `PLAN_DISTANCIA` y cambia solo el texto del renglón de la meta de ahora (con el editor abierto, el plan que sigues y la franja de «ahora»). No rehace la lista. `VP._filas` expone los renglones para el banco.
- `src/Alfa_Rutas/PaginaPlanes.lua`: `PLAN_DISTANCIA` → `luego`. Solo rehace la página si está a la vista, con su antirrebote de 0,3 s, como antes de la mejora 15. Cerrada, no cuesta nada.
- Prueba: `prueba_179_optimizacion_planes_vista.lua`. Con el árbol de antes de este arreglo fallaba en el editor («A 400 yd» tras caminar 160 yd) y en la tarjeta. `falla_antes.py` también falla con HEAD, pero solo porque `VP._filas` no existía (con HEAD la distancia sí se pintaba: el error lo trajo la mejora 15). El tercer paso revisa que, con la ventana cerrada, caminar no rehaga la página.
- En el juego: con «Mis planes» abierto en tu plan y una meta de lugar, al caminar la distancia del renglón baja sola, más o menos cada 1,5 s.

## Revisión #18: la cuenta de memoria apartada, con tope

Lo que dijo el revisor era cierto. `B.AlApartar` está puesto desde que carga Alfa. Las tareas con un id en su clave (`comercio.materiales.<objeto>`, `uso.vistos.<clave>`, `rutas.escolta.<misión>`, `mazmorras.vencerAviso.<enc>`, `manada.bienvenida:<nombre>`) dejaban cada una su tabla hasta el /reload.

- `src/Alfa_Nucleo/Medidas.lua`: hay un tope de `M.TOPE_APARTADO` = 250 claves por tipo. Al pasarlo, se quedan con su nombre las 125 que más apartaron y lo demás se suma en «otras». Sale como «tareas (otras)» en `/alfa rendimiento`, y el total no cambia. Podar ordena unas 250 entradas cada ~125 claves nuevas. Pasa después de medir, así que no se cuenta como basura de nadie.
- Prueba: `prueba_179_optimizacion_apartado.lua`. Con 8000 claves de una sola vez, antes guardaba 8001 y ahora 376 (tareas + eventos). Con 1500 tareas del reloj de una vez, guardaba 1515 y ahora 153. El total de KB se conserva, y la que más aparta sigue saliendo primero y en `/alfa rendimiento`. `falla_antes.py` falla con HEAD.
- En el juego no se ve nada distinto. En una sesión larga, `/alfa rendimiento` puede decir «tareas (otras)».
