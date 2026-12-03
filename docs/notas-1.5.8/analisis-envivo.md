# 1.5.8 — Análisis «envivo»: lo que el jugador ve mientras camina (flecha, línea, rastreador, Hoy)

Solo análisis. No se tocó `src/`, `motor/` ni `tools/` salvo tres escenas nuevas (`tools/banco/analisis158_envivo_*.lua`).
Build en `dist158-envivo`; la 1.4.6 y la 1.5.6 se armaron en worktrees temporales (ya borrados). Scripts en
`docs/notas-1.5.8/envivo/` (`correr.py`, `escena_146.lua`). El análisis «anterior» (`analisis-anterior.md`) llega por otro
lado a lo mismo sobre la búsqueda (reinicio por moverte, reuso del camino viejo, red de bots); aquí el foco es **lo que se
ve**: si la flecha y la línea dicen lo mismo, cuánto tardan en enterarse y qué se queda pegado.

## Resumen

1. **La captura de Toxic se reproduce exacta**: tras un /reload en Marjal Revolcafango, la flecha va por Senderos (**4384 yd**
   por camino; Toxic vio 4395) y la línea del mapa (y del minimapa) se queda con la **red de bots: 29 982 yd** que suben hasta
   Vallefresno; con puntos se corta a los 700 y «no llega a Tanaris». La línea **nunca se entera** de un camino nuevo.
2. Las causas que más pesan: (a) la línea compara la **tabla** del camino y Seguir.lua **reusa la misma tabla**; (b) los 30 s
   tras entrar la flecha toma la red de bots (29 981 yd, la vuelta por media Kalimdor); (c) mientras busca, la flecha va
   derecho y la línea dibuja **otra cosa** (la red); (d) caminando 30–40 yd junto al camino la flecha **apunta hacia atrás**
   el 40 % del tiempo y su distancia **sube** aunque te acerques (1.4.6: nunca).
3. Una búsqueda larga **se tira** si te alejas 66 yd de donde empezó: a caballo y 30 cuadros/s, Theramore→Gadgetzan tarda
   **26,7 s** (1.4.6: 6,1 s) y una ya hallada se **desecha**; con el cuadro de Alfa ocupado, 22,8 s a pie.
4. Tras salirte del camino, el plan se rehace «por rodeo» y sale **«Camina» al maestro de vuelo** (dos caminatas seguidas): la
   flecha te manda 62 yd al grifo, 170° fuera, y ya no se corrige.
5. Propuesta: una sola geometría con versión (flecha = línea siempre), una búsqueda de la flecha que nunca se tira y alcanza al
   jugador, un seguidor por proyección (nunca hacia atrás), la red de bots fuera de la flecha, y un plan sin «caminata a un
   nodo». Cada pieza con su escena de banco **con el jugador caminando y el reloj de verdad**.

---

## Cómo se midió

- **El jugador camina de verdad** (`analisis158_envivo_caminar.lua`): cuadros de 1/60 o 1/30 s, el reloj fiel del banco
  (`RELOJ_FIEL()`: cada `C_Timer.After(0)` corre en el cuadro siguiente, como el juego), `BANCO_FIEL=1` (debugprofilestop real:
  los 3 ms por cuadro de Senderos y los 8 ms de `N.Tarea` se cumplen de verdad), datos reales de Senderos (las 5 franjas de
  Kalimdor y las 4 del Este, cargadas a pedido) y de la red de viaje. Cada 0,1 s una muestra de la flecha (`V.Muestra`, lo que
  hace su OnUpdate lejos del destino); cada 0,5 s se compara la línea (`Trayecto.Caminos()`, lo que dibujan el mapa de Alfa, el
  del juego y el minimapa) contra el camino que sigue la flecha (`S.camino.pts`). El jugador sigue la flecha (lo que hace
  Toxic), el camino bueno, o camina junto a él a 15/30/40 yd.
- **La 1.4.6** (`docs/notas-1.5.8/envivo/escena_146.lua`): los mismos casos sobre Polestar (`Nav.Sample`, `Walk.Aim`,
  `Follow.lua`, el buscador de Alfa_Nav con sus mapas), worktree de `v1.4.6` con `upstream/` copiado. El banco de la 1.4.6 no
  tenía el descompresor del juego (`C_EncodingUtil`): **Polestar nunca corrió con sus mapas en el banco** (todo «nodata»); se
  agregó con zlib de Python (su costo no cuenta en el reloj del buscador: en el juego es nativo). Para repetirlo: la escena va
  en `tools/banco/` del worktree, armado con `ALFA_DIST=<tmp>/dist146 python -I tools/build.py`, y su `tools/banco/run.py` lleva
  tras `g.PY_ADDON_FILES = addon_files` las líneas `import base64 as _b64, zlib as _zl`,
  `g.PY_INFLATE = lambda s: _zl.decompress(_b64.b64decode(s))` y `g.PY_B64 = lambda s: _b64.b64decode(s)`; `correr.py` con
  `RAIZ` apuntando al worktree y `prueba.SITE` al `.venv` del proyecto.
- **La 1.5.6**: la misma escena en un worktree de `v1.5.6` (antes del presupuesto compartido y de las franjas); su
  `Se.Olvidar()` suelta también lo cargado, así que la escena marca los paquetes de Senderos como no cargados al limpiar.
- **Juego real** (solo leer): `WTF\...\Toxic-Darunia\SavedVariables\Alfa.lua` del 02/12 20:57: el viaje guardado
  (`alfaViaje.sigue`: una caminata de 4260 yd de Theramore a Dirge Hojágil, «Pueblo enemigo: Gadgetzan»), el último vuelo
  (`enVuelo` 37→32, Punta de Nijel→Theramore), velocidades (`pie = 7`), `lineStyle = "dots"`; `Alfa_Nucleo.lua` de la cuenta:
  `medidas` de la sesión de las 20:21 (1.5.7): 36 min, **7 cuadros de más de 50 ms** del addon Alfa (pico 247,5 ms), cuadro de
  `N.Tarea` más cargado 13,5 ms; `errores` sin nada de Viaje. Las capturas 5 y 6 de Toxic (Theramore, 65.5 66.6).

Para correrlo: `ALFA_DIST=dist158-envivo python -I tools/build.py` y
`ALFA_DIST=dist158-envivo python -I docs/notas-1.5.8/envivo/correr.py analisis158_envivo_caminar.lua ENVIVO_CASO=captura`
(casos: theramore, theramore30, theramore30carga, theramoreMontado, ventormenta, desvio, desvioLargo, entrada, entradaLarga,
captura, paralelo, paraleloBarrens; `ENVIVO_OFF=30` da el detalle). También `analisis158_envivo_theramore.lua` y
`analisis158_envivo_tamanos.lua`. Las escenas terminan con 0 errores.

---

## 1. ¿Qué punto sigue la flecha y cuándo cambia?

| Momento | La flecha apunta a… | Dónde (código) |
|---|---|---|
| Destino nuevo, sin camino aún | **derecho al destino** (o al fin del tramo de ahora) | `Seguir.lua:907-946` `directa`, `:799-851` `S.Apuntar` |
| Búsqueda corriendo («preparando») | derecho; vuelve a preguntar cada **2 s** (`RECAMINO`) y al terminar la búsqueda | `Seguir.lua:716`, `Senderos.lua:1474-1478` |
| Camino de Senderos | el punto `ca.i` del camino: avanza si está a tu alcance (8–20 yd según tu velocidad) **o** si ya pasaste su proyección y vas a ≤ 22,5 yd del tramo siguiente | `Seguir.lua:537-551`, `:759-766` |
| Te saliste > 45 yd del tramo (160 con la red) | al **punto más cercano del camino viejo** (puede estar detrás) mientras se busca otro | `Seguir.lua:555-566`, `:769-773` |
| Senderos falló, está «por cargar» o «después» (los 30 s tras entrar) | la **red de bots** (CMaNGOS: ~600 puntos por continente) con reintento a los 4 s; por un fallo, al moverte 60·2ᵏ yd | `Senderos.lua:1480-1500`, `Seguir.lua:737-744`, `:612-683` |
| Camino hallado lejos de donde lo pediste | si la nueva pregunta sale a ≤ 66 yd (8 celdas) de la vieja: el **camino viejo** con tu posición pegada al principio (vale 120 s); si más lejos, otra búsqueda entera | `Senderos.lua:799`, `:1336-1384` |
| Plan de tramos | se revisa cada 3 s caminando; se rehace a los 30 s y 50 yd solo si cambian vuelos/barcos (las caminatas no cuentan) | `Seguir.lua:394-447` |
| Un camino que mide > 1,6× la recta (y ≥ 200 yd) | **se replanea** el viaje con ese «rodeo» (una vez por destino, también a media caminata) | `Seguir.lua:572-590`, `Ruta.lua:163,206-209` |

**Cuánto tarda en llegar un camino a la flecha** (Senderos de una vez, 15 viajes; cuadros = lo que diga el tope más lento,
400 nodos o 3 ms por cuadro; `analisis158_envivo_tamanos.lua`):

| Viaje | Recta | Camino | Nodos | Llega a 60 / 30 cuadros/s | Lo que caminas mientras (30 c/s, a pie / montado) |
|---|---|---|---|---|---|
| Mercaderes → Abadía | 756 | 1098 | 1 984 | 0,3 / 0,6 s | 4 / 7 yd |
| Orgrimmar → Encrucijada | 2729 | 3058 | 7 959 | 0,7 / 1,4 s | 10 / 16 yd |
| Ventormenta → Centinela | 1870 | 2359 | 10 454 | 0,6 / 1,2 s | 8 / 13 yd |
| Astranaar → Splintertree | 2296 | 2658 | 58 361 | 2,5 / 5,0 s | 35 / 56 yd |
| Forjaz → Thelsamar | 1873 | 3436 | 66 110 | 2,8 / 5,5 s | 39 / 62 yd |
| **Theramore → Dirge** | 3408 | 4979 | 67 953 | 3,4 / 6,8 s | 47 / **76** yd |
| Forjaz → Menethil | 1095 | 7390 | 119 752 | 5,1 / 10,2 s | **71 / 114** yd |
| Encrucijada → Brackenwall | 2717 | 4246 | 129 662 | 5,7 / 11,4 s | **80 / 127** yd |
| Encrucijada → Cima del Trueno | 2732 | **lejos** | 205 879 | 10,6 / 21,2 s y luego **la red** | 149 / 238 yd |
| Cima del Trueno → Mojache | 3227 | **lejos** | 167 310 | 7,8 / 15,6 s y luego **la red** | 109 / 175 yd |

En negritas lo que pasa de **66 yd**: ahí la búsqueda se tira (causa 4). En el juego hay que sumar el resto de Alfa en el cuadro
(`N.Tarea`) y la carga de cada franja.

**En vivo, con el jugador caminando** (`analisis158_envivo_caminar.lua`; 1.4.6 con `escena_146.lua`):

| Caso | 1.4.6 (Polestar) | 1.5.6 | 1.5.8 (código de la 1.5.7) |
|---|---|---|---|
| Theramore → Dirge, a pie, 60 c/s | camino a los **3,0 s** | **nunca** en 60 s (9 búsquedas sin puntos) | 5,0 s |
| Ídem, 30 c/s | 5,9 s | nunca | 8,3 s |
| Ídem, 30 c/s, el resto de Alfa usa 6 ms | — | 36,7 s (4 tiradas) | **22,8 s** (1 tirada a los 12,6 s) |
| Ídem, montado (11,2 yd/s), 30 c/s | 6,1 s | 31,3 s (4 tiradas) | **26,7 s** (2 tiradas, 1 hallada y **desechada**) |
| Ídem, recién entrado (/reload) | — | la red 45 s | la **red 28 s** (29 134 yd), Senderos a los 36,4 s |
| Mercaderes → Abadía, 60 c/s | 1,6 s | 0,2 s | 0,5 s |

Lo que se ve mientras tanto: la flecha **derecho** al destino (Theramore: 3408 yd «al sur», por las montañas) y la línea del
mapa con **la red de bots** (la vuelta de 30 090 yd). En la 1.4.6 la flecha iba derecho al **primer paso obligado** del plan
(la puerta de Ventormenta, el elevador de Las Mil Agujas: su planeador partía la caminata en pasos), que ya es buena dirección.

## 2. ¿La flecha y la línea dicen lo mismo? ¿Qué se queda pegado?

**No.** En la escena `captura` (la de Toxic) la línea y la flecha coinciden 26 s de 50 y discrepan 24 s; en `entradaLarga`
(120 s caminando tras un /reload) discrepan **92 s**; tras un desvío en Theramore (`desvioLargo`), **36 s, hasta el final**.
Junto al camino a 30 yd (`paraleloBarrens`), 48 s de 60. Lo que se queda pegado o espera algo que no llega:

| Qué | Se queda… | Por qué (código) | Se vería en el juego |
|---|---|---|---|
| **La línea** (mapa de Alfa, del juego, minimapa) | con el **primer** camino de la caminata, para siempre | `Trayecto.lua:360-366` firma = `(S.version, S.camino, S.ci, aPie)` y `:422`; `Seguir.lua:732-734` mete cada camino nuevo **en la misma tabla** `S.bufCa`. Un camino nuevo no avisa nada (`ALFA_VIAJE_RUTA` solo al planear o pasar de tramo, `Seguir.lua:316-327`) | la flecha va por un lado, la línea por otro |
| La línea mientras la flecha busca | con la **red de bots** | `Seguir.lua:1283-1287` → `V.Camino(..., LEER)` → `Senderos.lua:1493-1495` | la vuelta por media Kalimdor mientras la flecha va derecho |
| La línea de una ruta larga con puntos | cortada a **700** puntos (minimapa: 900) | `Trayecto.lua:63,734`; `LineaJuego.lua:33` | «no llega a Tanaris» |
| La flecha tras entrar (login, /reload, portal, barco a otro continente) | en la red de bots **30 s** | `Senderos.lua:61` (`TOPE_ENTRANDO = 2500` nodos los primeros 30 s) → «despues» → `:1208` `Se.despues` → `V.SenderosPendiente` → `Seguir.lua:737-738` reintento de la red cada 4 s; `fallos` con lo que falta de los 30 s (`:1216`) | «me manda a dar vueltas»: 29 981 yd |
| Un camino hallado | **120 s** para quien pregunte a ≤ 66 yd de donde se pidió | `Senderos.lua:798-799,1340,1373-1382`; `desde()` pega tu posición al principio (`:1349-1358`) | salirte cerca del inicio te regresa al inicio del camino viejo |
| «Sin camino» / «lejos» | 180 / 120 s en 300 / 250 yd | `Senderos.lua:787-792` | la red de bots un buen rato |
| El plan «por rodeo» | todo el viaje | `Seguir.lua:583` (una vez por destino), `Ruta.lua:163` salta solo la caminata **directa**: caminar a cualquier nodo (el grifo) y de ahí al destino cuesta la recta ×1,25 y gana; los tramos «pie» seguidos no se juntan (`Ruta.lua:224-236`); `mismoCamino` ignora las caminatas (`Seguir.lua:394-404`) | «Camina» al maestro de vuelo, 62 yd, la flecha a 170° |
| El rumbo del rastreador | dice hacia dónde queda el **destino** («al sur»), no hacia dónde apunta la flecha | `Seguir.lua:914`, `:1031` (`ult.dn/dw = S.haciaN/O`) | «4395 yd al sur» con la flecha al oeste |

**Lo que sí dicen igual:** flecha, rastreador, Hoy y la ficha del mapa dan la **misma distancia y el mismo tiempo**
(`V.UltimaMuestra`, 1.5.5): en la captura, 4395 yd y «10 min» en los dos. El problema no es la cuenta: es que la **línea** no
dibuja lo que sigue la flecha.

**Cada cuánto:** flecha 0,05–0,25 s (`Arrow.lua:62-67`); rastreador y Hoy 1 s; minimapa hasta 15/s si te mueves y un vistazo cada
0,5 s; mapa del juego al abrirlo o al caminar 10 yd; la línea del mapa de Alfa **solo** si cambia la firma (o cada 2 s mientras
la flecha no tiene camino). Re-pregunta de la flecha: 2 s; plan: 3 s / 30 s+50 yd; red: 4 s.

## 3. Contra la 1.4.6 y la 1.5.6, cuadro por cuadro

**1.4.6 (Polestar, `upstream/polestar-0.3.7.2/Polestar/Nav/Walk.lua` y `Follow.lua`; solo ideas):**
- La búsqueda de la flecha es **una** y nunca se reinicia por moverte: mientras corre no se vuelve a preguntar (`Walk.lua:1073`,
  `token == nil`); al llegar, el seguidor **te alcanza** donde vas (`landX/landY`, `Follow.Catch`, `Walk.lua:895,1038`). Es
  **urgente**: 3 ms enteros por cuadro antes que lo demás (`Walk.lua:923`, `PathJobs.lua`, `Path.budget = 3`).
- Mientras busca: un **boceto** al instante (`FindCoarse`, `Walk.lua:925-937`) y la flecha derecho al **primer paso obligado**
  del plan (el planeador parte las caminatas en puertas, puentes y elevadores).
- El seguidor va por **proyección** sobre el camino (ventana de 60 yd hacia adelante, histéresis 4 yd), apunta al punto más
  lejano a ≤ 35 yd de ti y ≤ 45 yd adelante en el camino, se detiene en las esquinas; junto al camino en campo abierto apunta
  adelante **a la vista** (hasta 100 yd del camino, 150 yd adelante, revisando la línea); si te alejas, al camino **10 yd
  adelante de tu proyección, nunca atrás** (`Follow.lua:126-142`). Pide otro camino al salirte **25 yd** (no si hay un punto a
  la vista), cada 2 s (10 s si faltan más de 2000 yd) (`Walk.lua:201-206`).
- Cada camino nuevo avisa `NAV_ROUTE_GEOMETRY` (`Walk.lua:338-340`): la línea siempre es la de la flecha.
- Por eso «caminabas 1 o 2 s y ¡pum!»: el camino llegaba en 1–3 s (6 a 30 c/s) y te alcanzaba donde ibas; si te salías,
  25 yd bastaban y la pregunta nueva no se tiraba; y caminar junto al camino no te jalaba de regreso.

**Medido, caminando junto al camino** (Los Baldíos, Encrucijada → Trinquete, 1349 yd, terreno abierto, `paraleloBarrens`; error
del rumbo de la flecha contra el rumbo del camino; 120 muestras):

| A un lado | 1.4.6: mediana / p90 / hacia atrás (≥ 90°) | 1.5.8 |
|---|---|---|
| 0 yd | 0° / 7° / 0 | 0° / 2° / 0 |
| 15 yd | 13° / 38° / **0** | 35° / 79° / 0 |
| 30 yd | 24° / 60° / **0** | 2° / **151°** / **47** |
| 40 yd | 21° / 62° / **0** | 1° / **148°** / **50** |

El detalle a 30 yd (1.5.8): la flecha se queda **11 s en el mismo punto** (`i=3`), a 105–112° (hacia atrás y al lado) y la
distancia **sube de 1379 a 1437 yd** mientras caminas hacia el destino; luego `fuera` → otra búsqueda → bien unos segundos → otra
vez. Theramore a 30/40 yd: 52 % y 59 % de las muestras hacia atrás.

**1.5.6:** el mismo seguidor y las mismas cachés que hoy, pero una búsqueda larga casi nunca daba puntos (se marcaba «hecha» al
empezar a alisar y nadie la seguía; lo arregló la 1.5.7): Theramore a 60 o 30 c/s, **flecha derecho los 60 s** con 9 búsquedas
sin camino; tras entrar, la red 45 s. Tenía su propio presupuesto de 3 ms; la **1.5.7** lo metió en el cuadro compartido de Alfa
(`N.Tarea`, 8 ms entre todos): con el resto ocupando 6 ms, la flecha baja a 2 ms y Theramore pasa de 8,3 a **22,8 s** (y por
moverte, una búsqueda tirada). Las franjas (1.5.7) agregan un cuadro por franja y 0,5 s a 1 ms tras cada carga.

## 4. Causas raíz (por cuánto pesan en lo que ve Toxic)

### C1. La línea no se entera de los caminos nuevos de la flecha
**Evidencia.** `Seguir.lua:732-734` (`ca = S.bufCa or {}`: la misma tabla para cada camino) + `Trayecto.lua:360-366,422`
(la firma compara la tabla). Escena `captura`: flecha 4384 yd por Senderos, línea 450 puntos y 29 982 yd de la red, hasta el
final. `desvioLargo`: tras el desvío la flecha tiene otro camino a los 21,5 s y la línea sigue con el viejo los 36 s que quedan.
`paraleloBarrens` a 30 yd: 48 s de 60 con otra línea. Lo mismo el mapa del juego y el minimapa (`LineaJuego.lua:172-179` leen
`Trayecto.Caminos`). **Lo que ve el jugador:** la línea punteada se va por un lado y la flecha por otro; si sigue la línea,
«da vueltas que nada que ver». **Por qué el banco no lo vio:** ninguna prueba compara la línea con el camino de la flecha; las
de la 1.5.6 (R5/C1) **premian** no releer la ruta (cuentan `Tr.armadas`). **Cómo lo vería:** la escena compara cada 0,5 s.

### C2. Tras entrar al juego, la flecha va 30 s por la red de bots (y la línea se queda con ella)
**Evidencia.** `Senderos.lua:61,1081,1208,1216,252-257`; `Seguir.lua:737-738`. Escena `entradaLarga`: a los 0,2 s la flecha toma
la red (29 135 yd, Theramore→Barrens→Vallefresno→Desolace→Feralas→Las Mil Agujas→Tanaris); Senderos hasta los 35,8 s; la línea
se queda con la red 92 s. Toxic hizo /reload a las 20:57 probando esa misma ruta. Pasa tras **cada** pantalla de carga (portal de
mazmorra, barco o zepelín a otro continente). **Lo que ve el jugador:** la flecha lo manda al norte, por media Kalimdor; a los 30 s
cambia de idea; la línea nunca. **Por qué el banco no lo vio:** `PRUEBA_ENTRAR` + `NOW = NOW + 40` en todas las escenas de
navegación: se brincan la ventana de 30 s. **Cómo lo vería:** `FIRE_EVENT("PLAYER_ENTERING_WORLD")` y la flecha cuadro a cuadro.

### C3. Junto al camino, la flecha apunta hacia atrás (y la distancia sube)
**Evidencia.** El seguidor por índice de punto (`Seguir.lua:537-551,759-774`): un punto solo se suelta si estás a ≤ 8–20 yd o a
≤ 22,5 yd del tramo siguiente; si caminas 23–45 yd al lado nunca se suelta y queda atrás. A 45 yd, `masCercano` (`:555-566`)
apunta al punto más cercano del camino viejo, que también puede quedar atrás. Tabla de la sección 3: 1.5.8 hacia atrás el 39–42 %
a 30–40 yd; 1.4.6, nunca. **Lo que ve el jugador:** vas por un camino paralelo, una pradera o cortas una curva y la flecha te
regresa; la distancia aumenta aunque te acercas. Es el «te mandaba por un lugar que no era». **Por qué el banco no lo vio:** el
jugador del banco salta de punto en punto o pisa el camino exacto. **Cómo lo vería:** el modo `paralelo` de la escena.

### C4. Una búsqueda larga se tira al moverte 66 yd, y una ya hallada se desecha
**Evidencia.** `Seguir.lua:716` vuelve a preguntar cada 2 s; `Senderos.lua:1371` solo reconoce la búsqueda en curso si sales a ≤ 8
celdas (66 yd) de donde empezó; si no, `:1415-1421` empieza otra y la vieja termina «dejada» (`:1060`). Una hallada mientras
avanzabas tampoco se usa si ya estás a más de 66 yd (`parecida`, `:1341-1344`). Escena: montado a 30 c/s, búsquedas #1 y #2
**tiradas**, #3 hallada y **desechada**, #4 a los 26,7 s (1.4.6: 6,1 s). Con el resto de Alfa ocupado, a pie: 22,8 s. Tabla de
tamaños: Forjaz→Menethil, Encrucijada→Brackenwall y Theramore pasan de 66 yd a 30 c/s. **Lo que ve el jugador:** la flecha
derecho (por las montañas) 20–30 s y la línea con la red; si se detiene, llega. **Por qué el banco no lo vio:** las pruebas
corren un pedazo por cada `RUN_TIMERS(1)` (1 s del juego) con el jugador quieto, o cambian `V.Sendero` por uno falso
(`prueba_155_seguir.lua:65-82`); sin `BANCO_FIEL`, `debugprofilestop` da 0 y el presupuesto nunca aprieta.

### C5. Un camino nuevo a media caminata rehace el plan y sale «Camina al grifo»
**Evidencia.** `Seguir.lua:580-590`: cualquier camino nuevo de una caminata sola que mida > 1,6× la recta marca un «rodeo» y
replanea; `Ruta.lua:163` solo quita la caminata directa: ir a pie al maestro de vuelo de Ventormenta y de ahí a la Abadía cuesta la
recta ×1,25 y gana; los tramos «pie» seguidos no se juntan. Escena `desvio` (1.5.8 y 1.5.6 igual): a los 18,9 s el plan pasa a
`walk→(-8841,490) «Camina» | walk→Abadía`; la flecha dice 62 yd al grifo, a 167–179° del camino bueno, los 26 s restantes.
**Lo que ve el jugador:** «me manda a sitios donde no es». **Por qué el banco no lo vio:** ninguna escena se desvía caminando.

### C6. Mientras la flecha busca, la línea dibuja otra cosa
**Evidencia.** `Seguir.lua:1283-1287` → la red de bots (`Senderos.lua:1493-1495`) mientras la flecha va derecho. Theramore: la
línea con 447 puntos y 30 090 yd durante los 5–27 s de búsqueda. **Lo que ve el jugador:** dos indicaciones distintas desde el
primer segundo.

### C7. La red de bots como respaldo de la flecha
**Evidencia.** `Datos.lua:476-538`: de ti en recta al punto de bots más cercano, A* por ~600 puntos, y recta al destino. Le
faltan pasos (Marjal↔Tanaris por la costa, el elevador de Las Mil Agujas): Theramore→Gadgetzan da **30 090 yd** (8,8× la recta).
Encrucijada→Cima del Trueno y Cima→Mojache dan «lejos» en Senderos (205 879 y 167 310 nodos, 21 s a 30 c/s) y terminan en la red.
`analisis-navegacion.md` (1.5.5): mediana 1,49×, p90 3,17× la recta.

### C8. El presupuesto compartido y el tope de nodos
**Evidencia.** `Senderos.lua:1286-1290` (la flecha toma lo que deja `N.Tarea`, mínimo 1 ms), `:66` (`POR_CUADRO = 400`), `:64`
(`CALMA`: 0,5 s a 1 ms tras cada franja), `:1263-1276` (hasta 10 cuadros esperando una franja). WTF: `tarea` 13,5 ms de pico en la
sesión de Toxic. Pesa poco solo (de 8,3 a 22,8 s con 6 ms ocupados) pero multiplica C4.

## 5. Propuesta de rediseño

Objetivo: **la flecha y la línea son la misma cosa, siempre**; un camino nuevo llega en ~1 s y se ve en los dos a la vez; salirte
o caminar al lado se corrige solo sin tirones. Nada de Polestar: las ideas (seguir por proyección, alcanzar al jugador, una
búsqueda urgente) se reimplementan sobre Senderos con código propio.

### R1. Una sola geometría con versión (C1, C6) — `Seguir.lua`, `Trayecto.lua`, `LineaJuego.lua`
- `Seguir.lua`: `S.caminoVer` sube cada vez que `porCamino` pone un camino, cambia su fuente o se queda sin camino; emite
  `ALFA_VIAJE_CAMINO` (como mucho 2 por segundo). `V.Geometria()` devuelve lo que sigue la flecha: el camino de ahora desde tu
  proyección, o **la recta** al fin del tramo mientras busca (nunca la red de bots si la flecha no va por ella).
- `V.Trazos`: el tramo de ahora sale de `V.Geometria()`; los de después, solo lo ya hallado o recta (sin `LEER` a la red).
- `Trayecto.lua`: firma `(S.version, S.caminoVer, S.ci)`; oye `ALFA_VIAJE_CAMINO` → `cambio()`. `LineaJuego.lua` oye el mismo
  mensaje (`Lj.Redibujar`). Con puntos, el paso entre puntos crece para no pasar de `TOPE_TRAZOS` (la línea siempre llega).
- **Prueba:** en las escenas de caminar, línea = flecha en ≥ 98 % de las muestras de 0,5 s (hoy: 52 % en `captura`, 23 % en
  `entradaLarga`, 20 % en `paraleloBarrens` a 30 yd). En el juego, `/alfa viaje` dice «Línea = flecha (camino N)».

### R2. La búsqueda de la flecha siempre llega (C4, C8, C2) — `Senderos.lua`, `Seguir.lua`
- Una búsqueda **por meta**: mientras corre la de la flecha hacia esa llegada, `yaSabido` contesta «buscando» aunque te hayas
  movido; no se empieza otra hasta que termine. Al llegar, la flecha **te alcanza** en el camino (tu proyección en los
  primeros ~150 yd); solo si estás a más de 60 yd de él se busca otra desde donde estás (y esa tampoco se tira).
- Un camino hallado sirve aunque hayas salido a más de 66 yd: `desde()` corta el camino en tu proyección en vez de pegarte al
  principio (ni «tirar» ni «regresar al inicio»).
- La búsqueda de la flecha a la vista es **urgente**: sus 3 ms enteros cada cuadro (se anotan en `N.Tarea` pero no los recorta);
  el repaso sin flecha sigue con lo que quede. `POR_CUADRO` deja de mandar si el reloj fino existe (lo manda el tiempo).
- Al entrar: nada de la red. Mientras el paquete llega (8 s) la flecha va recta y la búsqueda espera; `TOPE_ENTRANDO` solo para lo
  que no es la flecha.
- Fase 2 (si con lo de arriba Encrucijada→Cima del Trueno sigue «lejos»): la búsqueda jerárquica por pedazos que propone
  «anterior» (H4 de ese análisis), para tener un primer camino en < 0,5 s en cualquier caminata.
- **Prueba:** Theramore montado a 30 c/s sin búsquedas «DEJADA» y primer camino ≤ 7 s (1.4.6: 6,1); a pie con 6 ms ocupados
  ≤ 9 s; tras `PLAYER_ENTERING_WORLD`, la flecha nunca sigue un camino > 2× la recta que no sea de Senderos.

### R3. Un seguidor por proyección (C3, parte de C4) — nuevo `motor/Alfa/Viaje/Seguidor.lua`, lo usa `Seguir.lua`
- Avance = tu proyección sobre el camino en una ventana hacia adelante (60 yd), con histéresis; **nunca hacia atrás**.
- Mira = el punto más lejano del camino a ≤ 35 yd de ti y ≤ 45 yd adelante de tu proyección, deslizándose entre puntos; se
  detiene en una esquina (giro > 40°) o un cambio de piso. Junto al camino, en campo abierto, el punto más lejano adelante (hasta
  150 yd) al que se llega en recta: la revisión ya existe en Senderos (`Se.Derecho`, `Senderos.lua:1121-1157`, celdas abiertas y
  unidas).
- Fuera del camino (> 25 yd y sin punto a la vista): la flecha al camino ~10 yd **adelante** de tu proyección mientras se pide
  otro (cada 2 s; 10 s si faltan > 2000 yd). Se quita `masCercano`.
- Distancia = recta a la mira + lo que queda del camino desde ahí (no sube mientras te acercas).
- **Prueba:** `paraleloBarrens` y `paralelo` a 15/30/40 yd: 0 muestras ≥ 90°, p90 ≤ 60° (lo de la 1.4.6); la distancia no sube
  más de 5 yd mientras el destino se acerca; desvío de 70 yd: rumbo bien (< 30°) a ≤ 1,5 s de pasar los 25 yd.

### R4. Un plan sin «caminata a un nodo» (C5) — `Ruta.lua`, `Seguir.lua`
- Al armar los tramos, dos «pie» seguidos se juntan en uno; un plan distinto de la caminata directa solo se acepta si lleva un
  vuelo, barco, portal, piedra o hechizo.
- `P.AlCaminoNuevo` solo con el **primer** camino del destino (no tras desviarte) y solo si existe una alternativa con transporte.
- **Prueba:** escena `desvio`: el plan sigue siendo una caminata; ningún plan de las escenas trae `walk` seguido de `walk`.

### R5. La red de bots fuera de la flecha (C7, C2)
- `V.Camino` no devuelve la red si mide más de 2× la recta: «sin camino» honesto (la flecha recta con «No conozco el camino a pie
  desde aquí») y se reintenta al moverte (como hoy). Al fallar por «lejos», otra búsqueda fuera de combate con el corredor o la
  fase 2 de R2.
- **Prueba:** Theramore tras entrar: nunca 29 000 yd; Encrucijada→Cima del Trueno: camino de Senderos o recta, nunca la red de
  3× la recta.

### Cómo se prueba que en el juego sí funciona
1. **Banco que camina**: una prueba `prueba_158_envivo.lua` hecha de `analisis158_envivo_caminar.lua` (reloj fiel,
   `BANCO_FIEL=1`, datos reales, jugador que se mueve cada cuadro a 7 y 11,2 yd/s, 30 y 60 c/s, con y sin 6 ms de otros) con las
   pruebas de R1–R5; `tools/falla_antes.py` debe verla fallar con HEAD (hoy fallan todas). Ninguna prueba de navegación nueva con
   `V.Sendero` falso.
2. **Medidas del juego**: `Nucleo/Medidas.lua` guarda por sesión: primer camino de la flecha (p50/p90 s), búsquedas tiradas, % de
   muestras línea ≠ flecha, % de muestras de la flecha a ≥ 90° del camino. Tras jugar, el WTF lo dice sin preguntarle a nadie.
3. **Con Toxic**: (a) Theramore → Dirge tras un /reload: la línea y la flecha iguales en ≤ 1 s, nunca la vuelta por el norte;
   (b) Ventormenta → Abadía caminando por la calle de al lado: la flecha adelante; (c) meterse 5 s por otra calle: corrige en 1–2 s
   y la línea cambia a la vez; (d) `/alfa viaje` en cada caso.

## 6. Lo que está bien (no tocar)

- **Una sola cuenta de distancia y tiempo** (`V.UltimaMuestra`): flecha, rastreador, Hoy y la ficha dijeron lo mismo en la captura
  (4395 yd, 10 min). Lo que falla es la línea.
- **Los caminos de Senderos son buenos**: Theramore 4979 yd contra 5002 de Polestar; Mercaderes→Abadía 1098 contra 1124. Los
  viajes cortos llegan en < 1 s (10 de 15 de la tabla a 60 c/s).
- **Una sola dueña de las búsquedas** (la flecha; el dibujo solo lee): no hay pleitos entre el mapa y la flecha.
- La cadencia y el giro suave de la flecha (`Arrow.lua:62-67`, `GIRO`), el repaso de 1 s sin flecha, el viaje guardado tras
  /reload (`recuperar`), el reintento con criterio de la red (NAV3) como idea.
- La 1.5.7 arregló que la búsqueda larga no diera puntos (1.5.6: nunca en Theramore).

## 7. Para repartir

| Qué | Archivos | Equipo |
|---|---|---|
| R1 geometría con versión, línea = flecha | `motor/Alfa/Viaje/Seguir.lua` (`porCamino`, `V.Trazos`, `V.Geometria`), `src/Alfa_Mundo/Trayecto.lua` (`firmaRuta`, oyente, `TOPE_TRAZOS` con puntos), `src/Alfa_Mundo/LineaJuego.lua` (oyente) | navegación + mapa (un solo dueño de `Trayecto.lua`) |
| R2 búsqueda que llega | `motor/Alfa/Viaje/Senderos.lua` (`yaSabido`, `parecida`, `desde`, `paso`/presupuesto, `TOPE_ENTRANDO`), `Seguir.lua` (re-pregunta) | navegación (con «anterior» para la fase 2) |
| R3 seguidor por proyección | nuevo `motor/Alfa/Viaje/Seguidor.lua` (+ `Viaje.xml`), `Seguir.lua` (`porCamino` sin `masCercano`) | navegación |
| R4 plan sin «caminata a un nodo» | `motor/Alfa/Viaje/Ruta.lua` (tramos), `Seguir.lua` (`P.AlCaminoNuevo`) | rutas/planeador |
| R5 red de bots fuera de la flecha | `Senderos.lua` (`V.Camino`), `Seguir.lua` (aviso «sin camino»), `Comando.lua` | navegación |
| Banco que camina + medidas | `tools/banco/prueba_158_envivo.lua` (de las escenas de aquí), `src/Alfa_Nucleo/Medidas.lua` | banco |
| Para Senderos/datos | Encrucijada→Cima del Trueno y Cima→Mojache «lejos» (205 879 y 167 310 nodos); confirmar en el juego que Theramore→Tanaris por la costa se camina (Senderos y Polestar lo dan, ~5000 yd); «Pueblo enemigo: Gadgetzan» en el viaje guardado (Gadgetzan es neutral: su grifo de la Horda cuenta como pueblo enemigo, `Seguir.lua:187-203`) | senderos / rutas |
| Para el mapa (lo pidió el coordinador) | Los **cuadros negros escalonados en la costa** (captura 5 y 6): el estilo «terreno» pinta los mosaicos del minimapa del juego (533 yd cada uno, `Lienzo.lua:20-42`) y `Lz.Bordes` (máscaras de `tools/bordes.py`) solo difumina el lado de un mosaico **que da a un hueco**; los mosaicos de costa que sí existen traen su mar oscuro y se ven como bloques negros sobre el agua de Alfa, en escalones del tamaño de un mosaico (≈45 px en la captura, lo mismo que 533 yd a ese zoom). Probable, no medido en el juego: revisar el canal alfa del agua de esos mosaicos y difuminar también por el agua dentro del mosaico (o pintar el agua de Alfa encima del mar del mosaico) | mapa |

**Choques:** R1 y R3 tocan `porCamino` (mismo equipo). `Trayecto.lua` también lo toca el equipo del mapa: que reciba
`ALFA_VIAJE_CAMINO`/`V.Geometria` hechos y solo los conecte. R2 y la búsqueda jerárquica de «anterior» van en el mismo archivo:
primero R2 (pequeño y medible), después la fase 2.
