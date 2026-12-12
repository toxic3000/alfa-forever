# Por qué el banco mentía (1.5.0, barrido tras la prueba de Toxic en el juego)

La 1.5.0 pasó todo el banco (`RESULTADO: todo bien`, con la serie `tools/serie150.py`) y en el
juego real tenía: el mapa de Alfa con las zonas como rectángulos encimados sobre el continente
estirado y borroso; una ruta absurda de la flecha (vuelo a Colina del Centinela para algo cercano);
la flecha en «Vuelve a tu cuerpo» después de revivir; la Enciclopedia lenta y movida de lugar; y
«Alfa_Bolsas se ha bloqueado» al saquear en pelea con las bolsas abiertas.

Cada error vivía en un lugar donde el juego simulado (`tools/banco/mock.lua`, `api.lua`) se portaba
distinto del cliente. Abajo, cada diferencia, qué escondió y qué se hizo: o el banco ahora se porta
como el juego (`tools/banco/fiel.lua`), o hay una revisión que avisa del uso arriesgado.

## El juego fiel: `tools/banco/fiel.lua`

Lo carga `tools/banco/run.py` después de `comun.lua`, en todas las escenas (y `tools/paridad.py`
lo carga también en el banco de la 1.4.6, para que las dos versiones corran en el mismo juego).

- **Siempre** (no cambia nada de lo que ya pasaba): `CreateVector2D` de FrameXML (de `referencia/`),
  la muerte en el orden del juego, `SetID`/`GetID`.
- **Con `BANCO_FIEL=1`** (lo ponen `tools/listo.py` y `tools/paridad.py`; una escena puede pedirlo con
  `-- banco: BANCO_FIEL=1`): pantalla de 768, mapas medidos, objetos que llegan tarde, letras de
  verdad, reloj de verdad para los presupuestos, lo protegido que se hereda y el detector de pelea
  si el banco no lo trae. Prueba propia: `tools/banco/prueba_150_fiel.lua`.

Datos que necesita (`tools/banco/fiel_datos.py`): `tools/mapas.json` (medido en el juego con
`/alfa mapas`) y los anchos de las letras de los `.ttf` de Alfa (con PIL).

## Las diferencias, una por una

| # | Lo que hace el juego | Lo que hacía el banco | Qué escondió | Ahora |
|---|---|---|---|---|
| 1 | **Máscaras**: `CreateMaskTexture` + `AddMaskTexture` recortan la textura con el alfa de la máscara (fuera de su rectángulo, nada). | `AddMaskTexture` no hacía nada y el dibujo (`render.py`) no las conocía: toda pieza salía rectangular. | Las zonas como rectángulos encimados del mapa de Alfa. | Lo hizo el agente del mapa en `mock.lua`/`dump.lua`/`render.py` (máscaras guardadas y aplicadas al dibujar). |
| 2 | **Arte de mapa**: cada mapa es de 1002x668 en piezas de 256; de cerca, el arte del continente se estira y se ve borroso. | El arte era un relleno plano sin resolución: estirarlo no se notaba. | El continente gigante y borroso detrás de las zonas. | `FIEL_ARTE_ESTIRADO(raiz)` mide cuántas veces se agranda cada pieza de arte (en pixeles de verdad, 1080/768) y avisa sobre 2,0; la paridad lo cuenta en el mapa de cerca (`mapa:cerca:1429`). El agente del mapa dibuja el arte con grano grueso en `render.py`. |
| 3 | **`C_Map.GetMapRectOnMap`**: los rectángulos de las zonas en su continente salen de su marco en el mundo y **se enciman** (Durotar y Orgrimmar, Elwynn y Ventormenta). | Una cuadrícula ordenada (`api.lua`, `BANCO_MAPA`): ninguna zona tocaba a otra. | Que el mapa encimaba piezas. | Con `BANCO_FIEL`, sale de `tools/mapas.json` (los marcos medidos): las zonas se enciman como en el juego. `GetMapInfoAtPosition` sale de la rejilla medida; `GetMapChildrenInfo`/`GetMapInfo` con el tipo y el padre medidos. |
| 4 | **Mundo ↔ mapa**: `GetWorldPosFromMapPos` existe; `GetMapPosFromWorldPos` sin mapa pedido contesta la zona del punto **por su área** y con mapa pedido no recorta a 0-1. | `api.lua` no tenía `GetMapPosFromWorldPos` (el código ni lo llamaba) y `GetWorldPosFromMapPos` daba nil; la serie usaba «el rectángulo más chico que lo contiene», siempre dentro de 0-1. | La ruta absurda (un punto del mundo pasado a un mapa que no lo contiene y de vuelta: el agente de rutas lo arregla con `prueba_150_rutas_sanas.lua`) y **54 000 conversiones** al abrir Hoy por primera vez (`Alfa_Mundo/Niveles.lua:140`, que en el banco nunca corría). | Con `BANCO_FIEL`, las dos conversiones de verdad (con la rejilla medida) y `FIEL_POSICION(c, wx, wy)` / `FIEL_POSICION_MAPA(mapa, x, y)` ponen al jugador en el mundo (`GetBestMapForUnit`, `GetPlayerMapPosition`, `UnitPosition` dicen lo mismo). |
| 5 | **`CreateVector2D`** de FrameXML. | Un comodín: todo vector salía nil sin error. | Código que construía vectores «funcionaba» con nil. | Siempre: el de `referencia/.../Vector2D.lua` (o uno mínimo igual). |
| 6 | **Lo protegido en pelea**: un marco seguro (plantilla `Secure*`, los botones de bolsa de Blizzard) **y todo marco que lo contiene** no se puede mover, mostrar, ocultar ni cambiar de tamaño en pelea; la lista de funciones protegidas es la de `IsProtectedFunction` de la documentación (`SetFrameLevel`, `Raise`, `SetScale`, `EnableKeyboard`, `Enable/Disable` de botones…). | Nada se bloqueaba; luego (agente de bolsas) se bloquean los marcos de plantilla protegida, pero **las bolsas del banco estaban vacías**: nunca se armaba un botón de bolsa. | «Alfa_Bolsas se ha bloqueado». | Con `BANCO_FIEL`, lo protegido se hereda al padre (la ventana de las bolsas y su porta); si el banco no trae detector (el de la 1.4.6), `fiel.lua` pone uno igual. La paridad llena las bolsas y saquea en pelea con ellas abiertas (`pelea:bolsas-abiertas-botin`): con HEAD, 165 acciones bloqueadas (`Alfa_Bolsas/Ventana.lua:741, 770-773, 1017`, `Botones.lua:272`). **(1.7.1: los botones de bolsa no son protegidos: `ContainerFrameItemButtonTemplate` no lleva `protected="true"` ni nada de lo que hereda. El banco ya no los cuenta, salvo con `BANCO_BOLSAS_PROTEGIDAS=1`.)** |
| 7 | **`SetID`/`GetID`** en todo marco (protegido en pelea). | No existían: los botones de bolsa de Blizzard no sabían su ranura. | — | Siempre, con el bloqueo en pelea. |
| 8 | **La muerte**: morir lanza `PLAYER_DEAD`; **liberar lanza `PLAYER_ALIVE` siendo fantasma** (`UnitIsGhost` sí); revivir en el cuerpo o con el ángel lanza **solo** `PLAYER_UNGHOST`; revivir por otro sin liberar, `PLAYER_ALIVE`. | `UnitIsDeadOrGhost` siempre false y las escenas lanzaban `PLAYER_ALIVE` como si fuera «reviviste» (`prueba_129_lya`, `131_nucleo`, `137c_bugs`, `140_dia`). | La flecha en «Vuelve a tu cuerpo» después de revivir. | Siempre: `FIEL_MORIR()`, `FIEL_LIBERAR()`, `FIEL_VOLVER_AL_CUERPO()`, `FIEL_ANGEL()`, `FIEL_REVIVIR_POR_OTRO()` con el orden del juego y `UnitIsDead/UnitIsGhost/UnitIsDeadOrGhost/C_DeathInfo.GetCorpseMapPosition` coherentes. La paridad muere y revive (`pelea:morir-y-revivir`): HEAD deja «LLEGASTE / Vuelve a tu cuerpo». |
| 9 | **Los objetos llegan tarde**: la primera pregunta por un objeto que no está en la memoria del juego da nil; el nombre llega después con `GET_ITEM_INFO_RECEIVED` / `ITEM_DATA_LOAD_RESULT` (uno por objeto: cientos al abrir una lista). | `GetItemInfo` siempre nil y `IsItemDataCachedByID` siempre true (se contradicen); **nunca llegaba un evento**: la tormenta de eventos (cada módulo que escucha rehace lo suyo) nunca se midió. | La Enciclopedia que tarda en el juego; listas que se quedan en «Cargando…». | Con `BANCO_FIEL`, nil y luego el evento (hasta `FIEL_OBJETOS_POR_VUELTA`, 40, por vuelta del reloj); `FIEL_OBJETOS_EVENTOS` los cuenta (la paridad lo anota por acción en `objetos`). |
| 10 | **El reloj de los presupuestos**: `debugprofilestop()` da milisegundos; una tarea «N ms por cuadro» se reparte en muchos cuadros. | Siempre 0: toda tarea con presupuesto se hacía de una vez y su tiempo se sumaba al clic. | Que el tirón de un clic y el trabajo de fondo se confundían (la Enciclopedia «tardaba 4-7 s» en el banco). | Con `BANCO_FIEL`, el reloj de verdad; la paridad separa `ms` (el clic mismo) de `msTotal` (con tres vueltas del reloj). |
| 11 | **La pantalla**: un monitor 1920x1080 con la escala de interfaz apagada mide **1365x768 unidades**; `GetScreenWidth/Height` dan unidades y `GetPhysicalScreenSize` pixeles. | 1920x1080 unidades a escala 1: una ventana de 1100x700 «sobraba» y en el juego casi llena la pantalla. | Ventanas movidas o que se salen (la Enciclopedia desplazada). | Con `BANCO_FIEL`, 1365x768 y 1920x1080 pixeles. `FIEL_FUERA_DE_PANTALLA()` avisa de las ventanas de Alfa que se salen (las que tienen `SetClampedToScreen` y caben no cuentan: el juego las mete). `BANCO_ESCALA` (1.4.5) sigue para la escala por marco. |
| 12 | **Medir un texto**: el juego mide con la letra de verdad; `IsTruncated` dice si se cortó. | 0,57 em por letra (0,64 en algunas escenas) e `IsTruncated` siempre false. | Valores de los deslizadores cortados («Solo si falta», «5 % de nivel»). | Con `BANCO_FIEL`, el ancho de cada letra de los `.ttf` de Alfa (`FRIZQT__`, la del juego, con la más ancha de Alfa), renglones partidos por palabra e `IsTruncated` de verdad; las medidas se recuerdan (en el juego medir es casi gratis). |
| 13 | **Las animaciones** (fundidos con `AnimationGroup`) y `OnUpdate` corren solos. | `CreateAnimationGroup` es un comodín y `RUN_TIMERS` no pasa los `OnUpdate`. | Una ventana con fundido queda a alfa 0 en el banco: parece vacía sin estarlo. | La paridad pasa 0,6 s de `OnUpdate` tras cada acción (`TIEMPO_CORTO`). Aviso para escenas nuevas: medir lo visible después de `TIEMPO`, no solo de `RUN_TIMERS`. |
| 14 | **Los temporizadores** (`C_Timer.After(s)`) esperan `s`. | `RUN_TIMERS` los corre todos al instante, en orden de llegada. | Orden y tiempos («a la vuelta de 2 s»). | Sin cambio (lo sabían las notas: `TIEMPO_CORTO`); anotado. |
| 15 | **Un global que no existe** da nil. | Da un **comodín** (verdadero y llamable): `if X then X() end` corre y devuelve nil. | `CreateVector2D` comodín; una escena que lee una variable sin poner lee algo verdadero. | Anotado; `fiel.lua` usa `rawget` para todo lo opcional. Aviso para escenas: `rawget(_G, "NOMBRE")`. |
| 16 | **Las bolsas tienen cosas** y el banco del juego también. | `GetContainerNumSlots` daba 0: bolsas vacías. | Botones de bolsa nunca armados (#6) y **«Tus bolsas están llenas · Te quedan 0 de 0 espacios»** en Hoy (en el juego, al entrar, antes del primer `BAG_UPDATE`). | La paridad llena las bolsas en su pelea; el «0 de 0» se arregló (`Alfa_Inicio/Recordatorios.lua`, `prueba_150_bolsas_sin_datos.lua`). |
| 17 | **`C_TooltipInfo`** da el nombre de un PNJ que no ves. | nil. | La flecha decía «Posadero»/«Banco» donde la 1.4.6 decía «Tabernero Grosk»/«Zikkel» (el banco no puede saber si en el juego llega el nombre). | Anotado para el juego (lista de `tools/listo.py`). |
| 18 | **`InCombatLockdown`** cambia; el juego entra y sale de pelea. | Siempre false salvo en las escenas que lo simulan. | #6. | La paridad tiene su pelea (`pelea:*`); `tools/listo.py` corre la serie y `prueba_140_dia` con el juego fiel. |
| 19 | **`GetRealZoneText(instancia)`** da el nombre de esa instancia. | No miraba el argumento: daba la zona del jugador. | En el banco toda mazmorra de la página Mazmorras se llamaba «Durotar» (la captura lo enseña; en el juego no pasa). | Con `BANCO_FIEL`, el nombre de la instancia. |

## Revisiones que quedan para el ojo humano

- `GetMapPosFromWorldPos` sin el tercer argumento: el juego puede contestar un mapa que no contiene
  el punto. Quien lo use así debe revisar que el resultado esté en 0-1 y vuelva al mismo lugar (lo
  hace `AlfaDatos.EnMapa` del agente de rutas).
- Todo oyente de `GET_ITEM_INFO_RECEIVED` / `ITEM_DATA_LOAD_RESULT` debe juntar los avisos
  (`N.Antirrebote`) en vez de rehacer en cada uno: en el juego llegan cientos seguidos.
- Lo que se esconde, mueve o cambia de tamaño en pelea: si el marco tiene adentro algo seguro, no
  se toca hasta `PLAYER_REGEN_ENABLED` (`N.FueraDeCombate`).

## Herramientas

- `tools/banco/fiel.lua` + `tools/banco/fiel_datos.py`: el juego fiel.
- `tools/banco/prueba_150_fiel.lua`: el juego fiel se porta como el juego.
- `tools/paridad.py` + `tools/banco/paridad.lua`: la 1.4.6 contra la de ahora (`paridad-146.md`).
- `tools/listo.py`: «¿está en condiciones para los jugadores?».

## Lo que encontró el barrido (29/11/2026, contra la 1.4.6)

Arreglado aquí (cada uno con su prueba, que falla con HEAD 18a3115):

- **«Tus bolsas están llenas · Te quedan 0 de 0 espacios»** en Hoy (y el recordatorio de bolsas con el módulo
  Bolsas apagado) al entrar, antes de que el juego diga cuántas casillas hay: `Alfa_Inicio/Recordatorios.lua`
  (`Rec.Bolsas` devuelve nil con 0 casillas). Prueba `prueba_150_bolsas_sin_datos.lua`.
- **Valores de los deslizadores cortados** («Solo si falta», «4 espacios», «5 % de nivel»): `Kit/Basicos.lua`
  (`K.Deslizador`, la cifra medía 52) y `Kit/Piezas.lua` (`P.PielDeslizador` volvía el valor a 44 después de
  medirlo; ahora también mide los pasos de en medio). Prueba `prueba_150_deslizador_valor.lua`.
- **Los comandos de la 1.4.6 con su nombre del motor** (`/alfa bags`, `near`, `talents`, `dungeons`, `instances`,
  `welcome`, `report`, `gear`, `alts`, `lookup`, `route`, `path`) contestaban «No conozco…»: ahora llevan al de
  Alfa (`Alfa_Nucleo/Comandos.lua`, `Co.VIEJOS`). Prueba `prueba_150_comandos_viejos.lua`.

Para los demás agentes (mandado al coordinador): las bolsas bloqueadas en pelea siguen con el árbol de hoy
(`Alfa_Bolsas/Ventana.lua` `acomodar` en `BAG_UPDATE`); `Alfa_Mundo/Niveles.lua` hace 54 000 conversiones de
mapa la primera vez que algo pide niveles de zona; la flecha tras revivir; sin guía ni flecha al entrar con un
personaje de nivel 23 sin guía guardada (la 1.4.6 tomaba la de la zona); la Enciclopedia deja 3 veces más basura.

Segunda ronda (pedido del coordinador):

- **`/alfa tabs`, `/alfa tab <n>`, `/alfa where`, `/alfa update`** vuelven con las piezas de Alfa
  (`Alfa_Nucleo/Comandos.lua`, `Co.VIEJOS_PROPIOS`: `AlfaGuia.Pestanas/ElegirPestana`, `C_Map`,
  `AlfaManada.VersionNueva`); **`/alfa guia` sin ninguna guía** abre «¿Qué quieres hacer?» en vez de esconder
  el rastreador vacío (`motor/Alfa/UI/Options.lua`). Prueba `prueba_150_comandos_motor.lua`. `/alfa arrow`
  sí hacía lo mismo que en la 1.4.6 (prende o apaga la flecha): el barrido no lo veía porque el ajuste se
  pone por `AlfaBase.PonerAjuste` (ahora también se espía).
- **Mazmorras «Para tu nivel ahora»** (`Alfa_Mazmorras/Vista.lua`, `recomendada`): las misiones para recoger
  solo inclinan la balanza entre las que te quedan a tu nivel (a 2 o menos de su mejor nivel). Con los datos
  de Alfa, a nivel 23 ganaban las Cuevas de los Lamentos (mejor a 20) al Castillo de Colmillo Oscuro (mejor a
  23). Prueba `prueba_150_mazmorra_nivel.lua`.
- **Comercio «25 % más lenta»** era del banco: la 1.4.6 corría en su propio banco, más liviano (sin el
  detector de pelea de `mock.lua`). En el mismo banco: 39 contra 44 ms (+13 %). `tools/paridad.py
  --rendimiento` ahora mide las dos versiones en el mismo banco.
- **Pantallas 6,1 contra 2,7 MB de basura** era del orden del barrido (lo que dejaba la acción anterior):
  sola, 2,5 contra 2,3 MB. La paridad ahora termina lo pendiente antes de medir una página o ventana.
- **El «‹» de volver** sigue en la 1.5.0 y funciona (abre una página, otra, y sale); en la captura no estaba
  porque esa corrida no tenía historial.
- **`docs/notas-1.5.0/revisar-en-el-juego.md`**: de 110 puntos a las 15 que solo el juego prueba
  (`tools/banco/referencia/en_juego.json`, en orden; bloquean), 39 notas que el banco ya prueba (con su
  escena; `tools/listo.py` las da por buenas si su escena pasa en prueba.py), 9 descartadas (notas de trabajo)
  y el resto sin bloquear.

## Para CLAUDE.md (pasos para publicar; lo pega el coordinador)

Después del paso 2 («`python -I tools/prueba.py` hasta que diga `RESULTADO: todo bien`»):

> 2b. `python -I tools/listo.py` (unos 15 min): prueba.py con su serie, la paridad con la 1.4.6
> (`tools/paridad.py`: lo mismo en el banco de la 1.4.6 y en el de ahora, con el juego fiel), lo que el
> juego bloquearía en pelea, las rutas sanas, abrir cada página contra la 1.4.6 (más de 25 % más lenta
> falla), las capturas lado a lado (`tools/banco/shot-paridad-*.png`, mirar las que lista) y la lista de
> lo que solo se ve en el juego (`docs/notas-1.5.0/revisar-en-el-juego.md`). Termina con dos líneas:
> **`LISTO PARA PROBAR EN EL JUEGO: sí`** (todo lo que el banco prueba está en verde) permite instalarlo,
> con el visto bueno de Toxic, para probarlo; **`LISTO PARA JUGADORES: sí`** (además, las 15 cosas que
> solo el juego prueba marcadas «ok» por Toxic) permite publicarlo. Lo revisado en el juego se marca en
> `tools/banco/referencia/revisado_en_juego.json` (`{"id": "ok"}`); un «roto/peor» de la paridad que esté
> bien a propósito se firma con su razón en `tools/banco/referencia/paridad_aceptada.json`. La salida queda
> en `dist-paridad/listo.txt`. Una escena nueva que mida lo que se ve usa `-- banco: BANCO_FIEL=1`
> (`tools/banco/fiel.lua`; por qué: `docs/notas-1.5.0/banco-vs-juego.md`).

Tercera ronda:

- **Basura de Planes** (5,7 contra 2,3 MB): no es de la página; al cargarse los datos de Alfa se arman los
  índices del mundo (Peligros y Servicios), que recorrían los PNJ con `AlfaDatos.Info` (una tabla guardada
  por PNJ aunque no sirva). Ahora miran el rango y las banderas en crudo (`AlfaDatos.Campos`) antes
  (`Alfa_Mundo/Peligros.lua` `deDatos`, `Servicios.lua` `leer`): 116 → 33 MB y 31 → 8 MB con el juego fiel,
  los mismos índices. Prueba `prueba_150_indices_basura.lua` (falla con HEAD). Lo que queda es
  `AlfaDatos.EnMapa` (5 158 pasos al mapa, cada uno con sus vectores): sacarlo del juego (la zona de cada
  aparición en `tools/datos.py`) lo decide quien lleva los datos.
- **Entrar y abrir por primera vez** (`python -I tools/paridad.py --carga`, `tools/banco/paridad_carga.lua`;
  `tools/listo.py` lo informa): mediana de 3, el mismo banco, juego fiel. 1.4.6 → 1.5.0: archivos leídos
  42,5 → 23,6 MB vivos; entrar 459 → 894 ms y 56 → 110 MB asignados; Enciclopedia por primera vez
  3 118 → 3 371 ms y 201 → 80 MB; Planes después 1 418 → 3 271 ms y 34 → 104 MB; memoria que queda
  76,5 → 64,1 MB. Entrar + Enciclopedia: 257 → 190 MB asignados y 75 → 57 MB vivos (menos), pero
  3 577 → 4 265 ms (+19 %, casi todo al entrar): la fila de la Enciclopedia no se firma.
- **`tools/listo.py` con dos veredictos**: «LISTO PARA PROBAR EN EL JUEGO» (todo lo del banco en verde: se
  instala con el visto bueno de Toxic) y «LISTO PARA JUGADORES» (además las 15 del juego marcadas «ok»: se
  publica).
- **Mapa de cerca** con la escala de verdad, en un armado limpio: la 1.5.0 llega a 2,0 veces (ninguna pieza
  pasa de 2,0); la 1.4.6 tenía 36 piezas sobre 2,0 y picos de 8 a 78 veces. El 3,9 de antes era de un
  armado de las 20:09, anterior a los últimos cambios del mapa.
