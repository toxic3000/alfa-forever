# 1.5.8 — Equipo 7 (banco): que el banco vea lo que Toxic ve

## Contrato (banco → todos) — LO PRIMERO

Los ayudantes viven en `tools/banco/comun.lua` (los carga `run.py` en toda escena) y lo que necesitan del juego
simulado en `tools/banco/mock.lua` / `api.lua`. **Son del equipo 7**: si te falta algo, pídelo (nota en tu `.md`,
sección «Para el banco») en vez de cambiarlos. Una escena que camina lleva en su cabecera:

```lua
-- banco: BANCO_FIEL=1
```

(los mapas medidos en el juego, `debugprofilestop()` de verdad: los «3 ms por cuadro» se cumplen de verdad). Sin
`BANCO_FIEL=1`, `CAMINANTE()` anota una falla y no camina.

### 1. El personaje — `JUGADOR(o)` (antes de entrar)

```lua
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35,
          oficios = { [185] = { 225, 225 } }, vuelos = { 2, 4, 32 }, piedra = { c = 0, wx = -3809, wy = -829 } })
JUGADOR_TOXIC()   -- el de Toxic: Alianza, humano guerrero 35, Cocina 225/225, sus 16 vuelos y su piedra (Menethil)
JUGADOR_HORDA()   -- tauren guerrero 30 de la Horda (Encrucijada, Cima del Trueno)
```

El banco de siempre es un orco de la Horda en Durotar: **una prueba de navegación nueva dice de qué bando es**.
`JUGADOR` cambia `UnitFactionGroup`, `UnitRace`, `UnitClass`, `UnitLevel`, `C_SkillInfo.GetSkillLineInfoByID`, los vuelos
conocidos (`AlfaCharDB.alfaViaje.conocidos`) y la piedra. Llámalo antes de `ENTRAR_FIEL()`/`PRUEBA_ENTRAR()`.
**Ojo con los vuelos:** con los de Toxic, Thelsamar → Menethil es volar y la flecha dice «toma el vuelo»; para medir
una caminata larga usa `vuelos = {}` (lo hacen `prueba_158_montado` y `prueba_158_cima`).

### 2. Entrar sin saltarse la ventana de entrada

| Ayudante | Qué hace (como el juego) |
|---|---|
| `ENTRAR_FIEL()` | En vez de `PRUEBA_ENTRAR()`: prende el reloj fiel **antes**, `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD(true, false)` y 1 s de cuadros reales. Nada de `RUN_TIMERS(15)` ni `NOW = NOW + 40`: los 30 s de «recién entrado» se viven. Quita la intro y la bienvenida como `PRUEBA_ENTRAR`. `ENTRADA_EN` = el `GetTime()` de la entrada. |
| `ENTRAR_FIEL({ recarga = true })` | Lo mismo con `PLAYER_ENTERING_WORLD(false, true)`: la vuelta 2 de un `/reload`. |
| `/reload` de verdad | Cabecera `-- banco: BANCO_RECARGA=2`. Vuelta 1 (`BANCO_FASE_RECARGA == 1`): armas el viaje y la escena termina (`PLAYER_LOGOUT`, se escribe lo guardado). Vuelta 2: todo Alfa carga de cero con lo guardado (el viaje en `alfaViaje.sigue`, la guía abierta) y entras con `ENTRAR_FIEL({ recarga = true })`. |
| `PANTALLA_DE_CARGA(c, wx, wy)` | Barco, zepelín o portal a otro continente: te pone ahí y dispara `PLAYER_ENTERING_WORLD(false, false)` y `ZONE_CHANGED_NEW_AREA`. Nada de Alfa se olvida (no es un /reload). Pone `ENTRADA_EN`. |

### 3. Caminar cuadro a cuadro — `CAMINANTE(o)`

```lua
local cam = CAMINANTE({ c = 1, wx = -4364.3, wy = -4413.8,   -- o { mapa = 1445, x = 65.5, y = 66.6 } (0-100)
                        fps = 60,                            -- 60 | 30 cuadros por segundo
                        vel = VEL_PIE,                       -- VEL_PIE = 7 | VEL_MONTADO = 11.2 yd/s
                        adentro = false,                     -- IsIndoors()
                        otrosMs = 0 })                       -- ms del cuadro que gasta «el resto de Alfa» (N.Tarea)
cam:Destino({ c = 1, wx = -7167.6, wy = -3848.15, nombre = "Dirge" })  -- V.Destino (mapa/x/y se sacan solos)
cam:Andar(20, "quieto")                                      -- parado 20 s
cam:Andar(60, "flecha")                                      -- sigue lo que dice la flecha (lo que hace Toxic)
cam:Andar(30, "ruta", { ruta = pts, lado = 30 })             -- por una ruta dada (lista plana), a 30 yd de ella
cam:Andar(8, "rumbo", { rumbo = cam:RumboFlecha() + math.pi / 2 })  -- hacia un lado fijo (desviarse)
local inf = cam:Informe("nombre")                            -- imprime «MIDE [nombre] ...» y devuelve lo medido
```

- **Un cuadro** (`cam:Cuadro()`): `NOW += 1/fps`, el `OnUpdate` de **todo marco visible** (el reloj fiel con cada
  `C_Timer`, `N.Reloj`, la flecha, el motor del minimapa, Trayecto...), y antes el trabajo ajeno de `otrosMs` dentro de
  `N.Tarea`. El jugador se mueve con `FIEL_POSICION` (UnitPosition, `C_Map`, el mapa y el minimapa ven lo mismo) y
  `BANCO_POSICION_CUADRO = true` (una posición por cuadro, como el juego). `GetUnitSpeed` da tu velocidad al moverte,
  `GetPlayerFacing` mira hacia donde caminas y se disparan `PLAYER_STARTED_MOVING`/`PLAYER_STOPPED_MOVING` y
  `ZONE_CHANGED_NEW_AREA` al cambiar de zona.
- `cam:Andar` para sola al llegar (`V.Muestra()` dice `arrived`) o al acabar sus segundos; en modo `"flecha"`, también
  cuando la flecha da una instrucción (toma el vuelo, el barco). Con `op.alCuadro = fn(cam)` corres tu revisión en cada
  cuadro; con `op.muestra = fn(cam, est, yardas, rumbo, fc)` en cada muestra de 0,1 s; `op.acercando = true` cuenta
  en `sube` lo que suba la distancia de la flecha.
- `cam:Medir()`: empieza a medir de cero sin tocar el destino (el que puso la guía o el que volvió tras el /reload).
- Sin cuadros de por medio: `CUADRO_JUEGO(dt)` / `CUADROS_JUEGO(seg, fps)` (un cuadro como el juego, sin caminante).
- `cam:Poner(c, wx, wy)`: un salto sin pantalla de carga (elevador, empujón). `cam.x, cam.y, cam.c`: dónde estás.
- `cam:RumboFlecha()`: hacia dónde apunta ahora la flecha (rad; 0 = norte, + hacia el oeste, como `GetPlayerFacing`).

**Lo que mide solo** (en `cam.m`, y `cam:Informe()` lo imprime):

| Campo | Qué es |
|---|---|
| `primerCamino` | s desde `Destino` (o `Medir`) hasta que la flecha sigue un camino de verdad (`FLECHA_CAMINO().fuente` ≠ `red`/`recta`: la forma cuenta) |
| `flechaT`, `lineaT` | cada muestra (t, x, y, est, rumbo, fuente, yd) y cada comparación de la línea, para revisar después (`SEGUNDOS_MAL`) |
| `porFuente[f]` | s que la flecha siguió cada fuente (`senderos`, `forma`, `red`, `recta`...) |
| `linea[e]` | muestras de 0,5 s de la línea del mapa contra la flecha: `igual`, `recta` (la flecha va derecho y la línea no inventa), `otra`, `nada` |
| `mini[e]` | lo mismo con lo que **dibujó** el minimapa (sus líneas o puntos en pantalla, pasados al mundo) |
| `atras`, `errores` | muestras de 0,1 s con la flecha a ≥ 90° del sentido de su propio camino (o de `op.ruta`), y la lista de ángulos |
| `sube` | yardas que subió la distancia de la flecha mientras te acercabas por la ruta (debe ser ~0) |
| `busquedas` | `{ empezadas, halladas, dejadas }` desde `Destino` |
| `maxFlecha`, `maxLinea` | el camino más largo que siguió la flecha / dibujó el mapa (yd): la red de los bots da ~30 000 |
| `alFin` | `{ est, yardas, fuente, linea }` al terminar |

### 4. Lo que se mide, suelto

| Ayudante | Devuelve |
|---|---|
| `FLECHA()` | `est, yardas, rumbo, medido` (de `V.Muestra()`; rumbo en rad, 0 = norte, + oeste) |
| `FLECHA_CAMINO()` | `{ pts = {x1, y1, x2, y2, ...}, fuente, version }` \| nil: el camino que sigue la flecha. Lee `V.CaminoFlecha()`/`V.Geometria()` si existe; si no, `S.camino` (1.5.7) |
| `LINEA_MAPA()` | `{ pts, kind }` del primer tramo de `Trayecto.Caminos()` (lo que dibujan el mapa de Alfa, el del juego y el minimapa) \| nil |
| `LINEA_MINIMAPA()` | `pts` del mundo de lo que el minimapa **dibujó** (`LineaJuego`, al revés de `Pines.Proyectar`) \| nil |
| `CERCA_DE(a, b, tol)` | la parte de la polilínea `a` (muestreada cada 10 yd) a ≤ `tol` yd de la polilínea `b` (0-1) |
| `CONTRA_RUTA(pts, x, y, rumbo)` | `grados, lado, falta`: la flecha contra el sentido de la ruta en tu proyección (0 adelante, 90 de vuelta a ella, 180 para atrás), yardas a la ruta, lo que falta por ella |
| `CAMINO_BUENO(desde, meta)` | `pts, yardas` del camino entero de los Senderos, sin cuadros (`P.sincrono`) |
| `BUSQUEDAS()` | `empezadas, halladas, dejadas` (de `V.SenderosMedidas()`) |
| `SEGUNDOS_MAL(muestras, ruta, grados)` | segundos de `cam.m.flechaT` con la flecha a más de `grados` del sentido de `ruta` (para «mientras buscaba, ¿apuntó al revés del camino bueno?», con el camino bueno pedido al final) |
| `OLVIDAR_CAMINOS()` | entre casos de una prueba: suelta el destino y lo buscado (lo cargado se queda, como en el juego) |
| `REVISA_GUARDADO(momento)` | el guardián (`N.RevisarGuardado`): falla si algo de lo guardado no se puede guardar. Con `BANCO_REVISA_GUARDADO=1`, `PRUEBA_FIN` lo corre solo |
| `LARGO(pts)`, `RECTA(a, b)`, `DIF_ANGULO(a, b)`, `RESTO_DESDE(pts, x, y)` | yardas; grados entre rumbos; la polilínea desde tu proyección |

### 5. Lo que el banco necesita de cada equipo (para no leer lo de adentro)

- **Equipo 2 (buscador):** `V.SenderosMedidas()` sigue con `buscadas` (búsquedas que empezaron: **una por pregunta o por
  rehacer desde ti, no una por pedazo** que se refina) y `halladas`. Las tiradas sin terminar: el banco toma lo más de
  `dejadas`/`tiradas` (lo que cuentas tú) y lo que ve él con `ultima` (cada una que pasa: tirada si acaba con
  `motivo == "dejada"` o si otra al **mismo destino** empezó antes de que terminara; varias a destinos distintos a la vez
  no cuentan). Revisado: con la 1.5.7 cuenta 4 en Thelsamar → Menethil; con tu buscador de las 22:10, 0. Si quitas
  `ultima`, deja `tiradas` de verdad (no un 0 fijo). `ultima.motivo == "lejos"` es lo que mira `prueba_158_cima`.
  `V.SenderoMeta()` sigue dando `R, C, capa, z` de la llegada del último camino. Con `P.sincrono = true`,
  `V.Sendero(c, x1, y1, x2, y2, nil, nil, z2)` sigue dando el camino entero sin cuadros (herramientas, `CAMINO_BUENO` y
  la prueba de ciudades), y `P.Senderos.Olvidar(true)` (o `V.OlvidarCaminos()`) suelta lo buscado. Si cambias algo de
  esto, deja un equivalente y anótalo en `buscador.md` («Para el banco»). Tu contrato (`buscador.md` §8) ya lo promete.
- **Equipo 3 (seguidor):** el banco lee `V.CaminoFlecha()` (o su alias `V.Geometria()`): `pts`, `fuente`, `version`
  (de `seguidor.md`). Con `fuente == "recta"` la flecha «no sigue camino» y la línea puede no dibujar nada. `V.Muestra()`
  sigue devolviendo `est, yardas, ángulo, norte, oeste, medido` (el banco la pide cada 0,1 s, como la flecha: pedirla
  otra vez en el mismo cuadro no debe cambiar nada). `Trayecto.Caminos()` sigue siendo la fuente de las tres líneas y
  `LineaJuego.Mini()` el trazo del minimapa (sus `lineas`/`puntos` con `uL`/`uP`).
- **Equipo 5 (destinos):** `AlfaDatos.Lugares(id)` con `alt` y `AlfaDatos.Altura(id, c, wx, wy)`: la prueba de ciudades
  los usa como la guía (y te mide con la altura de VMaNGOS de cada PNJ).
- **Todos:** la prueba de aceptación de tu área ya está escrita (abajo). Si un tope te parece injusto, dilo con cifras
  en tu `.md`; no lo cambies tú.

### 6. Cómo se corre

```
ALFA_DIST=dist158-<área> python -I tools/build.py
ALFA_DIST=dist158-<área> python -I tools/escena.py prueba_158_caso_toxic.lua
python -I tools/falla_antes.py prueba_158_caso_toxic.lua      # debe FALLAR con la 1.5.7 (HEAD)
```

Las que miden tiempos están en `SOLAS` de `tools/prueba.py` (corren solas, antes de las demás).

## Pruebas de aceptación (estado)

Todas caminan cuadro a cuadro con el reloj fiel y `BANCO_FIEL=1`; las cinco que miden segundos van en `SOLAS`.
«Falla con HEAD» = `python -I tools/falla_antes.py <prueba>` contra la 1.5.7 (02/12, 22:0x): las siete fallan por sus
revisiones (ningún error de Lua). «Ahora» = el `prueba.py` completo sobre el árbol de trabajo de las ~22:00, con los
equipos 1-6 a medias (una foto, no un veredicto: lo actualiza el coordinador al integrar).

| Prueba | Equipos que la hacen pasar | Qué exige (tope) | Con HEAD (1.5.7) | Ahora |
|---|---|---|---|---|
| `prueba_158_caso_toxic` (`BANCO_RECARGA=2`, 60 c/s) | 2, 3 (y 1 si cambia el camino) | Toxic (Alianza, humano 35, guía de Cocina) hace `/reload` en el Marjal 65,5 66,6: el destino vuelve (Dirge); camino de verdad ≤ **10 s** tras el /reload; nunca un camino ni una línea > **3 ×** la recta; nunca la red; línea y minimapa = flecha en ≥ **98 %**; parada, ≤ **3 s** a > 90° del camino bueno; caminando 40 s, hacia atrás ≤ 2 % y avanzas ≥ 80 % por el camino bueno | **falla**: red 30 s (29 983 yd), camino a los ~32 s, línea con la red 55 de 80 muestras | 22:00 (equipos a medias): solo falla el tiempo, **10,7 s** (tope 10) |
| `prueba_158_montado` (30 c/s) | 2, 3 | a) Thelsamar → Menethil a caballo: camino ≤ **12 s**, 0 tiradas, ≤ 2 búsquedas; b) Theramore → Dirge a caballo ≤ **7 s** (1.4.6: 6,1); c) a pie con 6 ms ajenos por cuadro ≤ **9 s**. En los tres: nunca la red, línea y minimapa = flecha (98 %) | **falla**: a) nunca en 40 s, 5 búsquedas, 3 tiradas; b) 21-22 s; c) 11-23 s | 22:00: a) **pasa**; b) 20 s, 3 búsquedas (1 tirada), minimapa 28 de 80; c) 13,7 s |
| `prueba_158_desvio` (60 c/s) | 3 (y 2) | a) junto al camino a 15/30/40 yd: 0 muestras ≥ 90°, p90 ≤ **65°** (1.4.6: 38-62°), la distancia no sube > 10 yd; b) salirte 30/50/80 yd: corrige ≤ **2,5 s**, nunca ≥ 120°, lo que falta no sube > 10 yd; c) salirte a los 2 s: nunca al inicio viejo | **falla**: a 30 yd 188 de 450 hacia atrás (p90 164°); 80 yd: 3,8 s; al empezar: 4,1 s al inicio viejo, corrige a los 6,8 s | 22:00: ya nada hacia atrás; la distancia sube 19-29 yd junto al camino; 50 yd: corrige en 3,5 s |
| `prueba_158_ciudades` | 1, 2, 5 | 317 PNJ de servicio de Ventormenta, Forjaz y Entrañas, desde adentro y desde afuera: todos con camino; nunca el suelo escondido (Ventormenta), la montaña de arriba (Forjaz, > 30 yd sobre el PNJ) ni las ruinas (Entrañas); Toxic camina a la Cocina de Ventormenta por las calles | **falla**: Ventormenta 98 por abajo; Forjaz 6 sin camino y 43 a la montaña (los dos lados); Entrañas 12/17 en las ruinas | 22:00: Ventormenta y Entrañas **pasan**; Forjaz 88 |
| `prueba_158_cima` (30 c/s) | 1, 2 | Horda: Encrucijada → Cima del Trueno y Cima → Mojache: camino de los Senderos ≤ **12 s**, nunca «lejos» ni la red, ≤ 2 × la recta | **falla**: «lejos» a los 18-21 s y luego la red (recta) | 22:00: sin «lejos» ni red; 16 y 21 s (tope 12); Cima → Mojache 2,3 × la recta |
| `prueba_158_barco` (60 c/s) | 2, 3, 4 | Toxic toma el barco Menethil → Theramore (el viaje lo lleva); tras la pantalla de carga el tramo es caminar; camino ≤ **10 s**; nunca la red ni > 3 × la recta; línea y minimapa = flecha; parado ≤ 3 s a > 90° del camino bueno; caminando, hacia atrás ≤ 2 % | **falla**: red 37 s (29 418 yd), 15 s a > 90°, línea con la red | 22:00: **pasa** |
| `prueba_158_guardado` (`BANCO_RECARGA=3`) | 7 (banco) | el testigo de guardado: tras salir bien dice «se guardó bien» (hueco 8 s); tras un cierre sin guardar dice que no vio ~3,5 min y el punto de `/alfa confirmar` lo dice; el guardián no ve nada malo en lo guardado y sí ve una función, una metatabla, un NaN y un ciclo | **falla**: no existe el testigo | **pasa** |

Topes: de la 1.4.6 donde hay cifra (montado 6,1 s, junto al camino 38-62°, re-pregunta ~1 s), del rediseño de los
análisis donde no (envivo R2/R3, caso R2); el /reload suma los 8 s que el paquete del mapa a pie espera tras entrar
(`ESPERA_ENTRAR`): por eso 10 s y no 4. `prueba_158_navegacion.lua` es la plantilla vacía de `nueva_version.py`
(no prueba nada: el coordinador decide si se queda).

## Lo guardado, como el juego (`tools/banco/run.py`)

- **Orden del juego** (analisis-guardado.md C): con `BANCO_GUARDADAS`, las variables guardadas de cada addon llegan
  **después de sus archivos y antes de su `ADDON_LOADED`** (antes: todas antes de cargar nada). Una variable guardada
  que un archivo crea mientras carga sale como `ERROR GUARDADA NACE <nombre> ... <traza>` (el juego la reemplaza y lo
  escrito en la de antes se pierde), salvo las aceptadas con razón (`NACEN_ACEPTADAS`: hoy solo la `AlfaDB`
  provisional de `Base/Ajustes.lua`, de solo lectura). `BANCO_GUARDADAS_ANTES=1` vuelve al orden de antes.
- **Alfa_Idioma antes que Alfa** (como el juego: el `.toc` de Alfa lo trae en `OptionalDeps`): con
  `BANCO_ORDEN_JUEGO=1`. No es el de fábrica todavía: destapa inglés colado en 7 idiomas («Para el coordinador»).
- El archivo de `BANCO_GUARDADAS` se sigue corriendo en el juego simulado (casos137c mete ahí `BANCO_CASO` y código que
  corre antes de los addons); lo que apartan es solo las variables guardadas de los `.toc`, hasta su addon.
- **Volcado estricto:** lo que el juego no puede guardar (función, marco o secreto, hilo, ciclo, clave que no es texto
  ni número, NaN, infinito) ya no se tira callado: `ERROR GUARDADO NO SERIALIZABLE <ruta> (<qué>)`.
- **El guardián** (`N.RevisarGuardado`, `src/Alfa_Nucleo/Guardado.lua`) y `REVISA_GUARDADO()`: `prueba.py` lo corre al
  final de `prueba_140_dia` (las tres: normal, `BANCO_SECRETOS=azar`, `BANCO_PELEA=azar`) y de cada cuenta vieja de
  `prueba_149_cuentas` (`BANCO_REVISA_GUARDADO=1`).
- **El testigo de guardado** (`src/Alfa_Nucleo/Guardado.lua`): `N.UltimoGuardado()` compara el /played del servidor
  con lo que Alfa guardó (`jugado` de `Alfa_Inicio/Jugado.lua` y la última vez que te vio `Sesion.lua`) y lo dice en
  `/alfa confirmar` («¿Se guardó tu última salida?»); si se perdió algo, una línea en el chat y en la caja negra de
  `/alfa errores`. Nada nuevo se guarda. Prueba: `prueba_158_guardado.lua`.

## Qué hice (y qué causa raíz de los análisis atiende)

El banco era ciego (PLAN, causa 10): buscaba de golpe, teletransportaba al jugador, se saltaba la ventana de entrada
(`PRUEBA_ENTRAR` + `NOW + 40`), su jugador era un orco en Durotar y ninguna prueba comparaba la línea con la flecha.

| Lo que no veía (análisis) | Ayudante que ahora lo ve |
|---|---|
| La línea del mapa pegada al primer camino (envivo C1, caso C1, caminos C3) | `cam:_linea` cada 0,5 s: `LINEA_MAPA()` (Trayecto.Caminos) y `LINEA_MINIMAPA()` (lo que el minimapa **dibujó**, pasado al mundo) contra `FLECHA_CAMINO()` |
| Los 30 s tras entrar con la red de los bots (envivo C2, caso C2, caminos C4) | `ENTRAR_FIEL()` sin saltarse nada, `/reload` de verdad con `BANCO_RECARGA=2`, `PANTALLA_DE_CARGA()` |
| Búsquedas tiradas al moverte, montado, cuadro ocupado (envivo C4/C8, anterior 1) | `CAMINANTE` cuadro a cuadro a 30/60 c/s, `VEL_MONTADO`, `otrosMs`, `BUSQUEDAS()` con las tiradas |
| La flecha hacia atrás junto al camino / al inicio viejo (envivo C3, caminos C6, anterior 2 y 4) | modo `"ruta"` con `lado`, modo `"rumbo"` para desviarse, `CONTRA_RUTA`, «al inicio viejo» en `prueba_158_desvio` |
| Pisos de las capitales (caminos C5) | `prueba_158_ciudades` con la altura de verdad de 317 PNJ (VMaNGOS) |
| El jugador de la Horda en Durotar (coordenadas C1) | `JUGADOR()`, `JUGADOR_TOXIC()` |
| El guardado (analisis-guardado C, B, A) | `run.py` como el juego, volcado estricto, guardián y testigo |

Archivos: `tools/banco/comun.lua` (ayudantes), `tools/banco/mock.lua` (`CON_ONUPDATE`: los marcos con OnUpdate, para que
un cuadro de verdad no recorra los miles de `ALL_FRAMES`), `tools/banco/run.py`, `tools/prueba.py` (`SOLAS`, `MODULOS`,
el guardián en `prueba_140_dia` y `prueba_149_cuentas`), `src/Alfa_Nucleo/Guardado.lua` (+ `.toc`, `Textos.lua` y
`textos/<loc>/Alfa_1.5.8-banco.json`), las siete `tools/banco/prueba_158_*.lua`, `tools/banco/referencia/ciudades158.lua`
(+ su generador `docs/notas-1.5.8/banco/ciudades.py`), `docs/notas-1.5.8/pruebas-juego.md`.

Velocidad: una prueba que camina 60 s a 60 c/s tarda ~5 s reales (solo se disparan los ~10-20 marcos con OnUpdate).

## Lo que no se pudo / límites honestos

- **El mapa del juego** (WorldMapFrame) no se mide aparte: lee los mismos `Trayecto.Caminos` que el minimapa y el mapa de
  Alfa (se mide la fuente y lo que dibuja el minimapa). Ninguna prueba abre el mapa del juego mientras camina.
- **Las pendientes y paredes de verdad** (la cresta del Marjal, caso C4): el banco no tiene colisiones; el jugador del
  banco pasa por donde diga el camino. Eso solo lo dice el juego: recorrido 1 de `pruebas-juego.md`.
- **Los segundos dependen de la PC**: el presupuesto de 3 ms es de reloj real; por eso esas pruebas van en `SOLAS`. Con 8
  pruebas a la vez, la 1.5.7 dio de 11 a 23 s en el mismo caso (`montado` c).
- `prueba_158_montado` a) y `prueba_158_cima` usan un jugador **sin vuelos** (con los de Toxic el viaje es volar).
- El testigo de guardado necesita «Tu tiempo jugado en Hoy» prendido (es lo que pide el /played); sin él dice «sin datos».

## Para el coordinador

- Las seis pruebas de navegación **fallan con HEAD** (`falla_antes.py`, ninguna por error de Lua) y fallarán en
  `prueba.py` hasta que los equipos 1-5 terminen: es lo esperado. Si un equipo pide bajar un tope, que traiga cifras.
- `tools/banco/prueba_158_navegacion.lua` es la plantilla vacía de `nueva_version.py` (pasa sin probar nada).
- `run.py` ya carga lo guardado como el juego y el volcado ya no calla: si una escena con `BANCO_GUARDADAS` empieza a
  dar `ERROR GUARDADA NACE` o `ERROR GUARDADO NO SERIALIZABLE`, es de verdad (con `BANCO_GUARDADAS_ANTES=1` se compara
  con el orden de antes).
- **Hallazgo (no es de navegación): el orden de carga del juego destapa inglés colado en 7 idiomas.** En el juego,
  `Alfa_Idioma` carga antes que `Alfa` (OptionalDeps). Con ese orden (`BANCO_ORDEN_JUEGO=1`), la serie 150 escenario 8
  falla en deDE, frFR, ptBR, ruRU, koKR, zhCN y zhTW: «Your guide», «About», «What you changed»... en inglés (105-143
  textos). Causa probable: `motor/Alfa/UI/Options.lua` traduce con `AlfaBase.T` al cargar (`TAIL`, línea ~250; la lista
  de la línea ~411; `add({ page = ... })`), antes de que exista el Núcleo, y `B.T` (`motor/Alfa/Interfaz/Textos.lua`)
  da entonces el inglés; con el orden de siempre del banco, `AlfaIdioma()` era el comodín de `api.lua` («esMX») mientras
  cargaba el motor y salía la clave en español, que luego sí se traducía. **Lo más probable es que un jugador alemán lo
  vea así en el juego.** No lo arreglé (no es mío ni de navegación) y `MODULOS` sigue en el orden de antes para no tumbar
  `prueba.py`; para verlo: `BANCO_ORDEN_JUEGO=1 python -I tools/serie150.py --dist <dist> --solo 8`. Cuando se arregle,
  el orden del juego debe quedar de fábrica.
- `prueba.py` completo a las ~22:00 (`dist158-banco`, el árbol con todos a medias): fuera de las pruebas de aceptación,
  fallan cosas de los otros equipos que están en obra (149_eta «buscando el camino…», 149_flecha, 150_senderos,
  151/152/155 navegación, 155_viajes, 150_flecha basura, 143_nucleo memoria de Alfa_Mundo, 145_opt basura de la flecha,
  sus propias `prueba_158_bordes/buscador/seguidor/senderos`), las notas de versión (Novedades/LoNuevo, del coordinador),
  `LEGAL` huellas de las franjas de Senderos (equipo 1: `legal.py --huellas`), `GUIAS` aviso de `guias_caminos.py`, y en
  `SOLAS` `140_control` (Lya 2,5 ms) y `150_carga_entrada` (13 ms): esas dos pueden ser ruido, corrí `falla_antes.py` a
  la vez. Mías: `137c_bugs` se rompió con la primera versión de `run.py` (ya arreglado: 137c, ajustes, 149_cuentas,
  140_revision y 150_recarga pasan) y la serie 8 con el orden del juego (ya no es el de fábrica, arriba).
- **MAPAS** (pedido del coordinador): `tools/prueba.py` corre `python -I tools/datos.py --mapas` (equipo 5) y falla si
  `tools/mapas.json` ya no coincide con el juego instalado; sin el juego (`ALFA_JUEGO_RAIZ` o la carpeta de siempre sin
  `Data`), solo avisa. Hoy: «coincide con el juego» (~5 s).
- `docs/MAPA.md` (`python -I tools/mapa.py`) y `textos.py generar`: ya corridos con `Guardado.lua`; si otro equipo
  agrega archivos o textos después, hay que correrlos otra vez al integrar.
- Las dos tablas compartidas que vio el análisis de guardado (`alfaViaje.sigue.legs[i].from/desde`, `lya.diaAyer`) no
  las marca el guardián (`op.compartidas` las enseña): no hacen daño; quien quiera ser estricto, `Seguir.lua` (equipo 3)
  y `Lya/Dia.lua`.

## Qué revisar en el juego

`docs/notas-1.5.8/pruebas-juego.md`: 8 recorridos (el de Cocina primero) y, del banco, el 8: `/alfa confirmar` →
«¿Se guardó tu última salida?» tras salir bien (y, si quieres, tras cerrar a la fuerza).

## CHANGELOG

- ES: Alfa sabe si tu última salida se guardó: en `/alfa confirmar`, «¿Se guardó tu última salida?» compara tu tiempo
  jugado con lo que Alfa guardó y te dice si el juego se cerró sin guardar (y cuántos minutos no vio).
- EN: Alfa knows whether your last logout was saved: in `/alfa confirmar`, "Was your last logout saved?" compares your
  played time with what Alfa saved and tells you if the game closed without saving (and how many minutes it missed).
- ES (calidad): las pruebas de Alfa ahora caminan como tú: cuadro a cuadro, montado o a pie, tras un /reload o al bajar
  de un barco, con la Alianza y la Horda, y revisan que la línea del mapa y la del minimapa sean el camino de la flecha.
- EN (quality): Alfa's tests now walk like you do: frame by frame, mounted or on foot, after a /reload or getting off a
  boat, as Alliance and Horde, and check that the map and minimap lines are the arrow's path.
