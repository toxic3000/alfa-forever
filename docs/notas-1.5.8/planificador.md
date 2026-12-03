# 1.5.8 — Equipo 4: el planificador (el plan del viaje)

Build en `dist158-planificador`. Dueño de `motor/Alfa/Viaje/Ruta.lua`, `Datos.lua`, `Puentes.lua`, `Aprende.lua`,
`Comando.lua`, `Fabrica.lua`, `tools/viajes.py` y `src/Alfa_Viajes` (generado); nuevo `tools/andar.py` (→
`src/Alfa_Viajes/Andar.lua`). Toque fino en `src/Alfa_Comodidades/VueloReloj.lua` (una sola cuenta de vuelos),
`motor/Alfa/Viaje/Senderos.lua` (una condición: pueblos neutrales; en `Seguir.lua` el equipo 3 ya la integró en su
`esEnemigo`), `Textos.lua` (bloque
`1.5.8 (planificador)`), `tools/prueba.py` (el guardián VIAJES), `tools/banco/prueba_154_naves.lua` (paso 4: compara lo
que tarda cada transporte, no el total con caminatas) y `tools/banco/prueba_149_flecha.lua` (Ventormenta > Forjaz acepta
vuelo o tranvía: con lo medido, 527 yd al grifo y 1013 al tranvía, volar son 336 s y el tranvía 318 s).

## Contrato (planificador → seguidor, buscador y quien pregunte)

**Lo que el plan consume del buscador** (`buscador.md` §6, §1 con `leer`), todo opcional (con `rawget`: sin el
buscador nuevo, el plan usa la tabla de abajo):
- `V.CostoCaminar(c, x1, y1, x2, y2) -> yardas, exacto | nil, "sinCamino"`: para cada caminata que **sale de ti**
  (preguntada hacia ti: `CostoCaminar(c, v, tú)`) o **llega al destino**. Solo se usa si `exacto == true`; con
  `"sinCamino"` la caminata cuesta 3 veces la recta (que gane un vuelo o un barco si lo hay; si no, se camina igual).
- `V.MedirCaminatas(c, x2, y2, lista, alTerminar)`: el plan de la flecha (`V.Ruta()` con `op.flecha`) lo pide **una vez
  por destino** (hacia el destino, con los lugares de la red a ≤ 4000 yd y tu lugar) y **hacia ti** (a lo más cada
  minuto y si te moviste 500 yd). Al terminar sube `P.version` (el plan se vuelve a preguntar; el mismo camino
  conserva su avance: `S.Revisar`). `V.CostosVersion()` va en la llave de la ruta guardada.
- `V.PedirCamino(c, x1, y1, x2, y2, { leer = true })`: si la flecha ya tiene su camino (`estado == "listo"`) hacia ese
  punto y salió a ≤ 150 yd de donde empieza la caminata, sus yardas **son** las de la caminata del plan (medida
  `"flecha"`): el plan dice el mismo tiempo que la flecha.

**Lo que el plan da** (`motor/Alfa/Viaje/Ruta.lua`):
- `V.Caminata(desde, hasta) -> yardas, medida | nil`: lo que se camina (mismo continente), con la misma cuenta que el
  plan, al instante. `desde = nil`: tú. Para la flecha mientras busca, el rastreador y Hoy (en vez de recta × 1,25).
- `V.AnotarCaminata(c, x1, y1, x2, y2, yardas[, fuente]) -> cambia`: **para el seguidor**. Cuando la flecha tiene el
  camino a pie de una caminata (o lo que queda de él desde tu proyección), que lo diga: el plan usa esas yardas para
  esa caminata y las que salen a ≤ 150 yd y llegan a ≤ 60 yd, por 10 min. `cambia = true` si difiere de lo que el plan
  suponía en ≥ 300 yd y ≥ 25 %: **ahí** vale `S.sucio = true` (rehacer el plan una vez); si no, nada. Reemplaza a
  `P.Rodeo`/`P.AlCaminoNuevo` (que siguen funcionando: el plan toma `P.Rodeo` como una medida más de la caminata de ti
  al destino, sin el atajo de antes).
- Cada tramo a pie trae `yardas` (lo que se camina, ya no la recta × 1,25), `recta` y `medida` (`"medido"`, `"flecha"`,
  `"rapido"`, `"tabla"`, `"recta"`, `"sinCamino"`); `segundos = yardas / tu velocidad` (la de `V.Velocidad`, la misma de
  `V.Segundos`): con la medida de la flecha, el plan, la flecha, el rastreador y Hoy dicen el mismo tiempo.
- **Nunca dos caminatas seguidas** en un plan; uno que no es la caminata directa lleva un vuelo, barco, portal, piedra
  o hechizo.
- `P.PuebloEnemigo(n, otro)` y `n.neutral` en cada maestro de vuelo de la red: un maestro de vuelo de una facción con
  otro de la otra (o de las dos) a ≤ 400 yd, o uno de las dos, es de un pueblo neutral (Gadgetzan, Bahía del Botín,
  Trinquete, Vista Eterna, Claro de la Luna, Bastión Cenarion, Capilla de la Esperanza de la Luz, Puerto de Torio,
  Refugio de Marshal, monte Hyjal, el puerto del este). **Viene marcado en los datos** (`Alfa_Viajes/Nodos.lua`, 6.º
  campo «N», lo escribe `tools/viajes.py`, `neutrales()`; el guardián VIAJES falla si falta una marca) y `Datos.lua`
  (`P.MarcarNeutrales`) aplica la misma regla a los que Alfa aprende en el juego. Quien busque pueblos enemigos salta
  `n.neutral` (ya lo hacen `Seguir.lua` `esEnemigo`/`puebloEnemigo` y `Senderos.lua` `enemigosPara`).
- `P.Anclas([ya])` (Datos.lua, de `Andar.lua`): las caminatas medidas entre lugares de la red. Se arman **en pedazos**
  la primera vez que el plan las pide (~25 ms en total, ≤ 2 ms por cuadro con `N.Tarea`, nunca en combate); mientras,
  la recta × 1,25; al terminar sube `P.version`. `ya = true` (el banco, herramientas) las arma de una vez.

## Qué hice (y qué causa raíz resuelve)

### 1. Caminatas de verdad en el plan (caso C3, envivo C5, PLAN causa 7)
- `Ruta.lua`: cada caminata del plan sale, de mejor a peor, de lo que midió la flecha (`V.AnotarCaminata`, `P.Rodeo`),
  del camino de la flecha (`V.PedirCamino` con `leer`), del costo exacto del buscador (`V.CostoCaminar`), de la
  **tabla de caminatas medidas fuera del juego** (`Andar.lua`) y, sin nada, de la recta × 1,25. Un punto cualquiera (tú,
  el destino) toma el rodeo (yardas / recta) de la pareja de lugares de la tabla más cercana a sus dos puntas, solo si
  están a ≤ 20 % de la caminata (≤ 700 yd): el maestro de vuelo de Bosque Vil no presta su rodeo a un punto de Costa
  Oscura a 700 yd al otro lado de la sierra.
- Dijkstra con dos estados por punto (llegaste caminando / llegaste en algo): **nunca dos caminatas seguidas**. Se fue
  el atajo del rodeo (saltar la arista directa y Dijkstra la esquivaba yendo a pie a un punto cercano: «camina al grifo»
  a 170° del camino). `P.Rodeo` sigue siendo leído, como una medida más.
- `tools/andar.py` (nuevo): con el mapa a pie de Alfa (`fuentes/senderos/<mapa>/red.pkl`, el terreno del juego
  instalado), un Dijkstra por celda (numpy + scipy del Python del sistema) **con el mismo costo que el mapa a pie
  empacado** (las diagonales del buscador, agua, caminos pintados del juego a 0,8, la pendiente de
  `senderos_pendiente.py` y fuera las zonas escondidas y los cierres, si las herramientas del equipo 1 están) mide lo
  que se camina entre los 242 lugares de la red (maestros de vuelo, muelles, portales, posadas, hechizos) a ≤ 9000 yd en
  recta: 7609 caminatas, 73 KB, ~11 min (con la pendiente y las zonas escondidas del equipo 1). Rodeo mediano 1,48
  veces la recta (p90 2,64): la recta × 1,25 se quedaba corta casi siempre. Sin las diagonales del buscador (red.pkl
  une cada celda con 4 vecinas) salía 1,69: se suman las de cada cuadro abierto.
- La llave de la ruta guardada 5 s ahora cuenta `op.conocidos` (el banco y quien pregunta por otro: antes daba la de
  antes) y las medidas.

### 2. Los vuelos de Forever (coordenadas C2)
- `tools/viajes.py` lee `TaxiNodes`, `TaxiPath` y `TaxiPathNode` del juego instalado: el lugar del juego de cada maestro
  de vuelo (Ventormenta estaba a 13,6 yd), los 7 de Forever (559, 3203, 3205, 3242, 3274, 3275, 3276: bit de personaje y
  montura; las copias 3206-3208 no) con su facción por las monturas, y **cada vuelo entre maestros de vuelo** con las
  yardas de su camino (3D: igual a las de CMaNGOS, mediana 1,000; el 6>59 de CMaNGOS, 203 799 yd, sale bien: 3800).
  63 → 70 maestros de vuelo, 270 → 290 vuelos (los 20 nuevos de Forever).
- Guardián `python -I tools/viajes.py --revisar` en `tools/prueba.py` (línea `VIAJES`): falla si el juego tiene un
  maestro de vuelo que se descubre o un vuelo entre maestros de vuelo que el paquete no trae, o uno a más de 20 yd; y
  `andar.py --revisar` si `Andar.lua` no está al día con los lugares de la red. Sin el juego instalado, pasa.

### 3. Tus vuelos anotados de verdad (coordenadas C3)
- `Aprende.lua`: al `PLAYER_CONTROL_GAINED` con el juego aún diciendo «en el grifo», vuelve a mirar cada 0,5 s hasta
  15 s (el tiempo cuenta desde el evento, no desde que el juego lo admite); y también al `FLIGHT_ENDED` del cronómetro.
  Al entrar, un `enVuelo` que ya no está en el aire se cierra (`P.CerrarVueloViejo`); uno en el aire (un /reload
  volando) sigue. **Sin migración 14**: `enVuelo` es de cada personaje y se cierra al entrar con él (una migración de la
  cuenta solo vería al de ese momento).
- Una sola cuenta: el cronómetro (`VueloReloj.lua`) anota también en la red (`V.Anotar`, el mismo vuelo visto por los dos
  en 90 s cuenta una vez), su `VR.Duracion` pregunta primero a la red, y lo que ya había medido cada personaje
  (`AlfaNucleoCharDB.vuelos.tiempos`, los 51 de Toxic) pasa a la red una vez por personaje (`VR.PasarALaRed`, marca
  `enLaRed`).
- Sonda en `/alfa viaje` («Vuelos medidos: N. Al bajar del grifo (n veces), el juego aún decía «en vuelo» k veces (a los
  2 s: j).») y en `AlfaDB.alfaViaje.sonda` (`aterrizajes`, `alEvento`, `medio`, `dos`, `aprendidos`, `cerrados`): el WTF
  lo dice tras jugar. Dos puntos en `/alfa confirmar` (rutas: «Alfa anota tus vuelos», «La ruta cuenta lo que de
  verdad caminas»). `/alfa viaje` dice de dónde salen las yardas de cada caminata.

### 4. Pueblos neutrales y el caso de Toxic (caso C6, envivo «Pueblo enemigo: Gadgetzan»)
- `n.neutral` (arriba). La flecha ya no avisa «Pueblo enemigo» al ir a Gadgetzan (antes: «Pueblo enemigo: Tanaris») y
  los Senderos no rodean sus maestros de vuelo.
- **A Dirge Hojágil** (`tools/banco/analisis158_planificador_dirge.lua`, con los 16 vuelos de Toxic, sin piedra):

| Desde | 1.5.7 | 1.5.8 |
|---|---|---|
| Theramore (maestro de vuelo) | a pie 609 s (4261 yd = recta × 1,25) | a pie 744 s, 5211 yd (tabla) — con el 39 conocido: vuelo 158 s + 23 s |
| Marjal 65,5 66,6 (la captura) | a pie 511 s | a pie 635 s, 4445 yd (la flecha mide 4395 por Senderos) |
| Menethil (posada) | — | a pie 44 s · barco a Theramore 273 s · a pie 729 s = 1046 s |
| Ventormenta | vuelo a Villa del Lago · a pie 670 s (recta) · barco 11391 · a pie 199 s = 1198 s | lo mismo con lo medido: vuelo 115 s · a pie 668 s (4674 yd) · barco 215 s · a pie 194 s = 1192 s; sin ese barco, vuelo 2>6>7 a Menethil · barco · a pie 729 s: 1442 s |

  Desde Ventormenta el barco al puerto del este **sí conviene** con lo medido (4 min menos que por Menethil); con la
  piedra lista, la piedra a Menethil (15 + 1046 s) ahorra ~130 s y la regla de siempre (≥ 2 min) la usa: lo que hizo
  Toxic. De Theramore la caminata medida sigue siendo la de la sierra (5211 yd): con la pendiente del equipo 1 esa
  cresta no sale cerrada; si en el juego no se pasa, se corta en sus cierres y `andar.py` otra vez. Si en el juego el puerto del
  este no se camina o el barco 11391 no corre, Toxic lo salta con «Saltar este tramo» y sale la de Menethil.
  (Cifras con el mapa a pie del 02/12 por la noche, ya con la pendiente del equipo 1; si lo vuelven a empacar,
  `andar.py` otra vez: ver «Para el coordinador».)

## Antes y después (medido)

- Prueba `tools/banco/prueba_158_planificador.lua` (BANCO_FIEL=1, datos reales, el personaje de Toxic): 9 pasos, 0
  errores; con HEAD (`python -I tools/falla_antes.py prueba_158_planificador.lua`) **falla en los 9** (44 errores).
- Costo del plan (prueba_149_viaje, 150 rutas): 0,89 ms de promedio, 2 ms la peor; las del caso de Dirge, 2-6 ms la
  primera vez (tope del cuadro: 8 ms).
- `prueba_150_rutas_sanas`: 0 rutas sin sentido (con el primer intento sin el límite de cercanía salían 11: el
  rodeo de un lugar al otro lado de una sierra; de ahí `CERCA_PARTE`).

## Lo que no se pudo / quedó para otros
- La pendiente: `andar.py` usa la del equipo 1 (`senderos_pendiente.py`) si está; si cambian cortes o multiplicadores,
  hay que volver a correrlo (y `legal.py --huellas`).
- No sé si el barco 11391 y el puerto del este se caminan en el juego: está en el terreno y en los datos del cliente;
  lo dirá Toxic (abajo).
- El nivel/peligro de la zona 2548 (Forever) no está en la ruta: el plan no sabe que es peligrosa (si lo es).

## Para el coordinador
- `src/Alfa_Viajes` cambió (Nodos, Vuelos, LEEME, toc y el nuevo Andar.lua): ya corrí `python -I tools/legal.py
  --huellas` al terminar (si alguien vuelve a correr `viajes.py` o `andar.py`, otra vez).
- Orden de las herramientas: `viajes.py` → `andar.py` (después de cada `senderos.py empacar` del equipo 1 también:
  `andar.py` lee su costo; ~11 min). `prueba.py` falla (VIAJES) si Andar.lua no tiene los lugares de Alfa_Viajes, y
  avisa («VIAJES: aviso») si el mapa a pie empacado cambió desde que se midió (la huella de `guias.py`, guardada en la
  cabecera de Andar.lua). **El equipo 1 seguía empacando al cerrar yo**: al final de la integración, `python -I
  tools/andar.py` y `python -I tools/legal.py --huellas`.
- `python -I tools/mapa.py` (archivos nuevos: `tools/andar.py`, la prueba).
- Para el seguidor: llamar `V.AnotarCaminata` cuando la flecha tiene su camino (y su `cambia` para `S.sucio`), y
  `V.Caminata(nil, fin)` como estimación mientras busca, en vez de la recta.
- `tools/prueba.py` con `ALFA_DIST=dist158-planificador` (1422 s, con otros tres equipos corriendo a la vez): VIAJES 0,
  IDIOMAS AL DÍA, TRAMPAS 0, CLAVES/JUEGO 0, POLESTAR 0, PARECIDO 0; las mías (`prueba_158_planificador`,
  `prueba_150_rutas_sanas`, `prueba_154_naves`, `prueba_149_flecha`, `prueba_149_viaje` en lo de rutas: 0,73 ms de
  promedio) pasan. Lo que falla no es del plan: buscador/seguidor/senderos a medio camino (`prueba_149_eta` «buscando
  el camino…», `150_senderos`, `151_navegacion`, `152_senderos`, `155_seguir`, `155_senderos`, `155_viajes` paso 3,
  `157_navegacion`, `158_buscador`, `158_caso_toxic` (minimapa 1 de 40), `158_cima`, `158_desvio`, `158_montado`,
  `158_seguidor`, la serie 1.5.0 «3 franjas al entrar»), tiempos con la máquina cargada (`140_control` Lya,
  `150_carga_entrada`, `150_motor_guias` 0,585 ms contra 0,55, `156_datos`, `157_integracion`), `143_nucleo`
  (Alfa_Mundo 668 KB), las notas de versión y `LoNuevo` (del coordinador), `docs/MAPA.md` atrasado y LEGAL
  (TerrainWorldMap en `Alfa_Mundo/CostaDatos.lua`, CREDITOS.md: equipo 6 / coordinador).

## Qué revisar en el juego (Toxic)
1. Vuela de un maestro de vuelo a otro y escribe `/alfa viaje`: «Vuelos medidos» sube en uno; el cronómetro, la próxima
   vez, dice ese tiempo.
2. En Theramore, flecha a Dirge Hojágil: `/alfa viaje` dice el tramo a pie «medido en el mapa a pie» con el tiempo de
   la flecha (no «10 min»); en Gadgetzan la flecha no dice «Pueblo enemigo».
3. Desde Ventormenta a Dirge sin piedra: el plan va por Villa del Lago y el puerto del este. Si al llegar al puerto del
   este no hay barco o no se llega a pie, dilo (con `/alfa viaje` y la coordenada): se quita de la red.
4. Si conoces el vuelo de Villa del Lago al puerto del este (3276), el plan lo vuela.

## CHANGELOG
- ES: «El viaje cuenta lo que de verdad caminas: la ruta mide las caminatas por el mapa a pie (ya no la línea recta) y
  dice el mismo tiempo que la flecha; nunca te manda a caminar hasta un maestro de vuelo para seguir caminando.»
- ES: «Los vuelos nuevos de Forever: 7 maestros de vuelo y 20 vuelos que el juego tiene (el puerto del este, el monte
  Hyjal...) ya entran en la ruta; donde el juego vuela, Alfa ya no camina.»
- ES: «Alfa anota tus vuelos de verdad al aterrizar (antes nunca lo hacía) y el cronómetro de vuelo y la ruta usan la
  misma cuenta.»
- ES: «Gadgetzan, Bahía del Botín y los demás pueblos neutrales ya no salen como «Pueblo enemigo».»
- EN: "Travel counts what you really walk: the route measures walks on the walking map (no longer a straight line) and
  says the same time as the arrow; it never sends you to walk to a flight master just to keep walking."
- EN: "Forever's new flights: 7 flight masters and 20 flights the game has (the eastern port, Mount Hyjal...) are now in
  the route; where the game flies, Alfa no longer walks."
- EN: "Alfa really records your flights when you land (it never did before), and the flight timer and the route share
  the same count."
- EN: "Gadgetzan, Booty Bay and the other neutral towns no longer show up as “Hostile town”."
