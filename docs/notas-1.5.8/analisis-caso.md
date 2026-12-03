# 1.5.8 — Análisis «caso»: Cocina Artesano desde Ventormenta, de punta a punta

Área: **caso** (build `dist158-caso`). Solo análisis: nada en `src/`, `motor/` ni `tools/` salvo la escena
`tools/banco/analisis158_caso_cocina.lua`; scripts en `docs/notas-1.5.8/caso/`.

## Resumen

1. **El destino es el correcto**: Dirge Hojágil (PNJ 8125), Gadgetzan, Tanaris 52,6 28,1; misión 6610 «Sorpresa de
   almejate» (nivel 35, Cocina 225). La guía lo dice y pone la flecha ahí a 0 yd de VMaNGOS y CMaNGOS.
2. **Lo que falla es el camino**, y la captura de Toxic se reproduce en el banco **al número** (65,5 66,6; «4395 yd ·
   ≈ 10 min»; el mapa con la vuelta por Baldíos, Sierra Espolón, Desolace y Feralas): tras una pantalla de carga
   (barco de Menethil, /reload) la flecha sigue **25-30 s la red de antes** (los bots de CMaNGOS: 29 983 yd, al
   **oeste**), luego cambia a los Senderos (4395 yd, al **sureste**) y **el mapa y el minimapa se quedan para siempre
   con la red de antes**: flecha y línea apuntan a 150-177° una de otra.
3. Tres respuestas distintas a la misma pregunta: el plan (recta × 1,25: 4261 yd, 609 s), la flecha (Senderos: 4989 yd
   por la sierra del sur del Marjal) y el mapa (la red de antes: 29 143 yd). Lo normal en el juego (por el Gran
   Elevador) son ~8700 yd. Ninguna pieza consulta a las otras.
4. La «vuelta» Theramore → Punta de Nijel → Theramore sale de ahí: con la línea del mapa pasando por Desolace, Toxic
   pidió «Buscar cerca: maestro de vuelo» (20:39), voló a Desolace, y Alfa (bien, según su plan) lo regresó a Theramore,
   con el mapa dibujando otra vez la vuelta entera por Desolace.
5. Arreglo de raíz: **una sola geometría del camino** (la de la flecha, versionada) que dibujan el mapa y el minimapa,
   **nada de la red de antes para guiar**, el plan **midiendo lo que de verdad se camina**, y un seguidor de la flecha
   que corrija en 1-3 s (hoy 6,5 s para notar que te saliste y ~10 s para el camino nuevo).

## 1. ¿A dónde debería ir de verdad?

| Qué | Dato | De dónde |
|---|---|---|
| Quien enseña Artesano | **Dirge Hojágil** (8125), carnicero, Gadgetzan: mundo (1, −7168,27, −3850,27, z 8,85) = Tanaris 52,6 28,1 | VMaNGOS y CMaNGOS (`creature`), iguales |
| La misión | **6610** «Clamlette Surprise»: nivel mínimo 35, Cocina 225; pide 12 Huevo gigante (12207), 10 Carne de almeja picante (7974), 20 Queso suizo de Alterac (8932); da el hechizo 18260 (lanza 18261: Artesano) | `quest_template` de las dos bases |
| Avisos opcionales | 6612 «I Know A Guy...» (Alianza, Daryl Riknussun, Forjaz) y 6611 (Horda, Zamja, Orgrimmar): solo mandan con Dirge | `creature_questrelation` |
| Huevo gigante cerca de Gadgetzan | Roc (5428, niv. 41-43, 34,7 %), Tanaris | `creature_loot_template` |
| Vuelo de Gadgetzan (Alianza) | nodo 39, Tanaris 51,0 29,3; Theramore → Gadgetzan es directo (4694 yd, ~158 s) **pero Toxic no lo conoce** | `Alfa_Viajes/Vuelos.lua`; su WTF (`conocidos`) |

¿Forever lo cambió? Nada en los datos dice que sí: ni lo aprendido de su cuenta (`AlfaNucleoDB.aprende`: no tiene a
Dirge ni a la 6610) ni el cliente (las misiones y quién enseña son del servidor). **A confirmar en el juego**: con Cocina
225/225, el instructor de Cocina de Ventormenta ¿ofrece Artesano? Si sí, Forever lo cambió y sobra el viaje.

**Cómo se llega de verdad** (humano 35, sus vuelos: 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80; piedra en
Menethil): piedra a Menethil → barco 176231 a Theramore → a pie hasta Gadgetzan. A pie desde Theramore hay tres
candidatos (escena, fase `estatico`, y `docs/notas-1.5.8/caso/elevador.py`):

| Camino a pie Theramore → Dirge | Largo | Por dónde |
|---|---|---|
| Senderos (lo que sigue la flecha) | **4989 yd** (×1,46 la recta) | al sur por la costa del Marjal, **sube la sierra** del borde sur (z 0 → 130, tramos de 45-49°; el tope del juego es ~50°), 2 km por la cresta y **baja** a las Llanuras Centelleantes (z 78 → −40 en ~200 yd) |
| Lo de siempre (Gran Elevador) | **8682 yd** (~21 min) | Baldíos → el Gran Elevador → Mil Agujas → Llanuras → Tanaris |
| La red de antes (bots de CMaNGOS) | **29 143 yd** (×8,55) | Baldíos 5492 > Sierra Espolón 4496 > Desolace 4727 > Feralas 6794 > Mil Agujas > Tanaris: los bots **no tienen el Gran Elevador** |

La cresta de los Senderos es **dudosa**: sale del terreno (pendiente ≤ 50°), ningún bot la usa, y el dibujo sobre el
minimapa del juego (`docs/notas-1.5.8/caso/sierra_captura_dirge.jpg`, de `tools/senderos.py ruta`) la muestra por el
valle de la Guarida de Onyxia y la cresta del sur. Si en Forever no se pasa (una pared invisible, un triángulo más
empinado de lo que mide la celda de 1 yd), la flecha manda a Toxic «a sitios donde no es». **Hay que probarla una vez
en el juego** (abajo, «Cómo se prueba»). Perfil de alturas: `docs/notas-1.5.8/caso/perfil.py`.

## 2. ¿A dónde lo manda Alfa hoy? (pieza por pieza)

**La guía** (`Of.Armar(185)`, `Of.MisionRango`): el rango 4 es `accept 6610` con Dirge, después «Completa» y «Entrega»
(la 1.5.5 ya lo armó así; el paso ya no sale palomeado: en el banco el 15 está «vivo»; en el juego de Toxic es el 13 de
17). El destino de la flecha: «Acepta…» Tanaris 52,6 28,1 → mundo (1, −7168,0, −3850,0): **0,4 yd** de VMaNGOS. Bien.
«Completa» apunta al Huevo gigante más cercano **sin mirar su nivel**: desde Ventormenta, a Duskwood 97 36,7 = Sombra
celeste (7376, **niv. 55-56**); desde Tanaris, Roc 41-43 (aceptable). Hoy y el rastreador leen la muestra de la
flecha (`V.UltimaMuestra`): dicen lo mismo que ella.

**El viaje que arma `motor/Alfa/Viaje/Ruta.lua`** (escena, fase `estatico` y `flecha` con `CASO_PIEDRA=1`):

| Desde | Tramos | Plan |
|---|---|---|
| Ventormenta con la piedra lista | piedra a Menethil 15 s · a pie 44 s · barco 176231 273 s · **a pie 586 s** | lo que hizo Toxic (el barco salió de Menethil a las 20:34:49, lo dice su cuenta) |
| Ventormenta sin piedra | a pie · vuelo 2>5 (Lago Bermejo) · a pie 4691 yd · barco 11391 (puerto del este → Puerto Bonvapor) · a pie | 1226 s |
| Muelle de Theramore / maestro de vuelo / la captura | un tramo a pie: 586 / 609 / 511 s (recta × 1,25) | |
| Punta de Nijel | vuelo 37>32 (309 s) · a pie 609 s | «regrésate a Theramore» |

Con el vuelo de Gadgetzan conocido (39), el plan sí cambia y es lo mejor: desde Theramore, vuelo 32>39 (158 s) + 23 s a
pie = **3 min**; desde Ventormenta, vuelo a Bahía del Botín, barco a Trinquete y vuelo 80>32>39 = 15 min. Toxic no lo
tiene: la primera vez a Gadgetzan es a pie (y ahí conviene que la guía diga «habla con el maestro de vuelo de
Gadgetzan» para la vuelta). (Ojo para quien pruebe `V.Ruta` con `op.conocidos`: la ruta guardada 5 s no mira ese campo
en su clave, `Ruta.lua` `clave()`; en el juego no pasa porque aprender un vuelo sube `P.version`.)

**Lo que dibuja el mapa** en esos mismos planes (`V.Trazos` → `Trayecto.Caminos`, el mismo que usa el minimapa,
`LineaJuego.lua`): desde Ventormenta, el último tramo a pie sale **con la red de antes, 29 417 yd** (el tramo que no es
el de ahora se lee con `op.leer`: sin caché de los Senderos, la red); sin piedra, el tramo Lago Bermejo → puerto del este
sale de **12 139 yd** cuando el plan cuenta 4691. En Punta de Nijel: el vuelo a Theramore y luego 29 143 yd de vuelta por
Desolace, **pasando junto a ti**.

**Lo que hizo Toxic (su WTF del 02/12, 20:57; solo números):** 20:26 abre «Cocina 1-300» · 20:34:49 barco Menethil →
Theramore (pantalla de carga) · 20:39 «Buscar cerca: maestro de vuelo» → Baldruc (Theramore) · 20:43-20:49 Lya cuenta
lore de tauren y de Desolace (vuela) · 20:49:31 pide el vuelo Punta de Nijel → Theramore (llega 20:54:38) · 20:54:40 el
viaje guardado: un tramo a pie de 4260 yd, 609 s, desde el nodo 32, con el aviso **«Pueblo enemigo: Gadgetzan»** · 20:57
la captura en 65,5 66,6 y /reload. El vuelo Theramore → Nijel de esa sesión no se puede probar (su tiempo ya estaba
anotado del 01/12), pero la pregunta por el maestro de vuelo y el lore de Desolace sí.

## 3. La ruta caminada en el banco (reloj fiel, 30 y 60 cuadros por segundo, el jugador se mueve)

Escena: `tools/banco/analisis158_caso_cocina.lua` (cabecera: fases y variables). El jugador sigue lo que la flecha dice
en cada cuadro a 7 yd/s; cada 5 s se anota flecha, viaje, camino de la flecha y lo que dibuja el mapa.

**a) La captura, tal cual** (`CASO_DESDE=captura CASO_PANTALLA=1`, 60 cps): 5 s derecho (191°, la recta por la sierra) ·
de t+5 a t+31 **la red de antes: 29 983 yd, rumbo 286° (oeste), «≈ 71 min»** · desde t+31 los Senderos: **4395 yd, 134°,
628 s (≈ 10 min)** · el mapa: **29 983 yd todo el tiempo, diferencia 152° con la flecha**. Es la captura de Toxic.

**b) Llegar en barco al muelle y caminar** (`CASO_DESDE=muelle CASO_PANTALLA=1`, 30 cps): ~10 s derecho al sur ·
~30 s la red al **noroeste (312°)**, «29 418 yd, ≈ 70 min»: el jugador camina ~200 yd hacia los Baldíos · luego los
Senderos (5007 yd, al sur): **la flecha da media vuelta** · el mapa sigue con la red (29 455 yd) y a los dos minutos
queda a **432 yd** del jugador y a **177°** de la flecha (el jugador acaba en 66,6 67,5 con «4336 yd al sur»: la
captura).

**c) Desde el maestro de vuelo sin pantalla de carga** (`CASO_ESPERA=35`): a 60 cps los Senderos tardan **~1 s** (a 30
cps, 6 s; mientras, la flecha derecho y el mapa con la red); luego todo coincide. Caminando: llega a Dirge en **709 s y
4964 yd** (la flecha bien pegada al camino: 0-30° casi siempre).

**d) Salirse del camino.** Un salto de 80 yd de lado: camino nuevo a los **5,2 s** (30 cps), y entre tanto la flecha
apunta **al oeste** (al punto viejo más cercano) y luego **al este** (el camino nuevo): una media vuelta. Irse de lado
caminando (60 cps): la flecha **lo nota a los 6,5 s (45 yd)** y el camino nuevo llega a los **9,8 s**. **En los dos
casos el mapa se queda con el camino viejo** el resto del viaje (hasta 205 yd lejos del jugador y 96° de la flecha).

**e) Lo que no pasó:** ninguna vuelta en redondo en marcha estable; ningún error de conversión de coordenadas (la
captura da exactamente 4395 yd: mapa ↔ mundo está bien); el plan no se rehace solo (0 planes nuevos en 700 s).

## Causas raíz (por cuánto pesan en lo que ve Toxic)

### C1. El mapa y el minimapa dibujan otro camino que la flecha (actualización que nunca llega)
- `Seguir.lua:732-733`: el camino de la flecha vive **siempre en la misma tabla** (`S.bufCa`); un camino nuevo (de la
  red a los Senderos, o tras salirte: `ca.fuera`) se escribe dentro de ella.
- `Trayecto.lua:360-366, 422`: el mapa vuelve a leer la ruta solo si cambia la versión del viaje, el tramo o **la
  identidad de la tabla** `S.camino`, o si `S.camino == nil` (`aPie`). Con la misma tabla, nunca: el dibujo se queda con
  el primer camino hasta que el viaje cambie de versión. `LineaJuego.lua:171-176` (minimapa y mapa del juego) usa los
  mismos caminos.
- Lo ve el jugador: la línea punteada por Desolace mientras la flecha y la ficha del mapa dicen «4395 yd · ~10 min».
- El banco no lo vio: ninguna escena compara `Trayecto.Caminos()` con `S.camino` **a lo largo del tiempo**; las de
  Trayecto miran la ruta una vez, recién armada. Lo ve la fase `caminar` de esta escena (diferencia ≥ 150° por minutos).

### C2. La red de antes (bots de CMaNGOS) guía y se dibuja, y tras cada pantalla de carga manda al revés
- `Senderos.lua:61`: los 30 s tras una pantalla de carga (`ENTRANDO`) una búsqueda pasa de 2500 celdas → «despues»;
  `Senderos.lua:1497`: entonces `V.Camino` da **la red de antes**; `Seguir.lua:737` la toma y la vuelve a pedir cada 4 s.
  `V.Trazos` (`Seguir.lua:1286`, `op.leer`) dibuja la red para todo tramo a pie sin caché de los Senderos (los que no
  son el de ahora, y el de ahora mientras busca).
- La red de Kalimdor **no tiene el Gran Elevador**: Theramore → Gadgetzan le sale 8,55 veces la recta, por Desolace y
  Feralas. `Datos.lua:521`: sin camino por la red, devuelve **la recta** (otro «camino» por montañas o el mar).
- Lo ve el jugador: al bajar del barco, tras un /reload o al salir de una mazmorra, la flecha apunta 25-30 s al lado
  contrario con «≈ 70 min» y luego da media vuelta; el mapa, con C1, se queda con la red. Es la vuelta que pidió el vuelo.
- El banco no lo vio: las pruebas de Senderos **se saltan la entrada a propósito** (`prueba_155_senderos.lua`:
  `TIEMPO(32) -- pasa la entrada`); ninguna pone un destino justo después de `PLAYER_ENTERING_WORLD`.

### C3. El plan no sabe cuánto se camina de verdad (y su corrección se esquiva sola)
- `Ruta.lua:168`: toda caminata vale la recta × 1,25. La única corrección, `P.Rodeo` (`Seguir.lua:572-588`), solo
  vale con **un** tramo, solo con los Senderos (no con la red) y sobre ≥ 1,6×, y solo para la arista inicio → fin
  (`Ruta.lua:207`): **Dijkstra la esquiva** pasando por cualquier punto cercano. Fase `rodeo`: con la caminata medida
  ×3 o ×8,5 el plan **no cambia** (desde la captura va derecho al maestro de vuelo de Gadgetzan, 39, que nadie conoce
  pero «se puede caminar hasta él», y de ahí 23 s a Dirge; desde el muelle y el maestro de vuelo, por el muelle o el
  nodo que están a 0 yd).
- Lo ve el jugador: «≈ 10 min a pie» en el plan cuando la caminata real puede ser 21 min (si la cresta no se pasa) o
  70 (la red); un barco o un vuelo que sí convendría nunca se propone. Hoy el plan dice 609 s, la flecha 713, la red
  4162-4283 s, según el momento.
- El banco no lo vio: `prueba_155_viajes` compara los segundos con los de la versión anterior, no con lo caminado.

### C4. El camino de los Senderos por la sierra (por confirmar)
- `tools/senderos_suelo.py:28` (`PEND_MAX = 50`) y el A* (`Senderos.lua`, costo por suelo/agua/camino, sin costo por
  pendiente) prefieren 4989 yd por la cresta a 8682 por el elevador. Si en Forever la cresta no se pasa, la flecha
  manda contra la montaña justo donde Toxic se paró (65,5 66,6 es el pie de la subida: z 4 → 119 en 400 yd).
- El banco no lo vio: `senderos_revisar.py` busca cortes que **no existen** en el juego (tramos de bots sin unir), no
  pasos que **sí existen en los datos y no en el juego**. Solo el juego lo dice.

### C5. La flecha tarda en notar que te saliste y apunta hacia atrás mientras
- `Seguir.lua:508`: `FUERA = 45` yd y `RECAMINO = 2` s; fuera del camino apunta al punto viejo más cercano
  (`masCercano`), y el camino nuevo puede ir para otro lado (media vuelta). Medido: 6,5 s en notarlo, 9,8 s el nuevo.
  Polestar (lo que Toxic recuerda: «caminabas 1 o 2 segundos y se actualizaba») usaba 25 yd, el avance por proyección,
  la vista directa a un punto más adelante y «alcanzar» un camino que llega tarde (`upstream/.../Nav/Follow.lua` y
  `Walk.lua`, comentarios de cabecera; solo las ideas).
- El banco no lo vio: ninguna escena mueve al jugador cuadro a cuadro; las de la flecha lo ponen en un punto y miran una
  muestra. Lo ve la fase `caminar` con `CASO_DESVIO` / `CASO_DERIVA`.

### C6. Detalles que confunden
- **«Pueblo enemigo: Gadgetzan»** (`Seguir.lua:178-205`, `269`): un pueblo neutral con maestro de vuelo de cada
  facción (Gadgetzan 39/40, Bahía del Botín 18/19, Vista Eterna 52/53) cuenta como enemigo por el de la Horda.
- El rastreador dice «al sur» (`Seguir.lua:914`, rumbo **al destino**) mientras la flecha sigue la red al oeste.
- Un tramo de vuelo se dibuja como recta entre sus escalas (no por la ruta del grifo).
- «Completa» elige la fuente más cercana sin mirar su nivel (Sombra celeste 55-56 para un nivel 35).
- El banco no lo vio: ninguna escena lleva a un pueblo neutral con la facción puesta ni lee el texto del rastreador
  contra el rumbo de la flecha. El aviso está en el WTF de Toxic (`AlfaCharDB.alfaViaje.sigue.legs[1].aviso`); el
  rumbo de la flecha lo imprime esta escena.

## Propuesta de rediseño

**R1. Una sola geometría (C1).** `Seguir.lua`: cada camino nuevo lleva `S.caminoVer` (sube en `porCamino` al escribir
puntos, también tras `ca.fuera`) y `V.CaminoVersion()`. `Trayecto.lua` `firmaRuta` usa esa versión, no la tabla.
`V.Trazos`: un tramo a pie sin camino de los Senderos se dibuja **recto y tenue, «por calcular»**, nunca con la red.
Prueba: cada segundo, `Trayecto.Caminos()[1]` = `S.camino` (mismos puntos) a lo más 1 s después de cada cambio.

**R2. Fuera la red de antes como guía (C2).** `Senderos.lua` / `Seguir.lua`: la flecha nunca sigue la red si mide más
de 1,5× la recta; mientras los Senderos buscan, flecha derecho **atenuada** y «Buscando camino…». La entrada no
recorta la búsqueda de la flecha (ya va en pedazos por cuadro: `ENTRANDO` solo para esperar la carga de franjas, 8 s);
las franjas de los tramos a pie se piden **al armar el plan**, no cuando la flecha pregunta. El camino hallado se guarda
en `sigue` (≤ 200 puntos) para que un /reload no vuelva a empezar. Prueba: tras `PLAYER_ENTERING_WORLD` en el muelle de
Theramore, la flecha nunca apunta a más de 90° del camino final por más de 3 s.

**R3. El plan mide lo que caminas (C3).** `Ruta.lua`: el costo de toda arista a pie que toca el inicio o el final sale
de una medida cuando la hay: (a) una tabla **hecha fuera del juego** con `fuentes/senderos` (nueva herramienta, p. ej.
`tools/andar.py` → `Alfa_Viajes/Andar.lua`: el largo por los Senderos entre cada par de maestros de vuelo, muelles,
portales y elevadores del mismo continente a < 6000 yd; ~70 puntos por continente), y (b) para las puntas, unas pocas
caminatas medidas con los Senderos en segundo plano (la idea de «medir los lugares del plan» de Polestar, propia), que
rehacen el plan al llegar. El factor medido vale para la arista por sus celdas, no solo 1 → 2 (adiós al atajo de la
fase `rodeo`). Prueba: con la caminata Theramore → Dirge medida a 8682 yd, el plan dice ~21 min y la flecha lo mismo.

**R4. Senderos con criterio de caminante (C4).** Costo por pendiente (≥ 35° ×2, ≥ 45° ×4) y un poco más lejos de todo
camino conocido; la cresta queda solo si de verdad ahorra mucho y entonces el paso lo dice («atajo por la sierra,
empinado»). Antes: **Toxic prueba la cresta una vez** (abajo). Si no se pasa, se corta en `tools/senderos_suelo.py` con
un parche de celdas cerradas (lista propia, como los elevadores).

**R5. Un seguidor de flecha que corrige en 1-3 s (C5).** `Seguir.lua` `porCamino`: avance por proyección sobre el
tramo, «fuera» a 25 yd, mientras llega el camino nuevo apunta **adelante** sobre el viejo (no al punto más cercano), y el
camino que llega tarde se «alcanza» desde donde ya vas. Prueba: deriva lateral a 7 yd/s → camino nuevo en ≤ 4 s y sin
giro > 90°.

**R6. Detalles (C6).** Pueblo enemigo: no cuenta un pueblo con maestro de vuelo de tu facción a < 300 yd. El rastreador
toma el rumbo de la flecha. El vuelo se dibuja por sus escalas reales (TaxiPathNode). «Completa»: preferir fuentes de tu
nivel ± 8.

**R7. El banco que lo ve.** Una prueba `tools/banco/prueba_158_caso_cocina.lua` sobre esta escena (`BANCO_FIEL=1`,
`RELOJ_FIEL`, 60 cps, `PLAYER_ENTERING_WORLD` antes del destino, el jugador caminando, un desvío y una deriva) que con
HEAD falla en: mapa ≠ flecha (C1), flecha a > 90° del camino final por > 3 s tras la carga (C2), plan que no cambia con
la caminata medida (C3), > 6 s para el camino nuevo (C5), aviso de pueblo enemigo en Gadgetzan (C6).

**Cómo se prueba en el juego (Toxic, 10 minutos):** 1) Menethil → barco a Theramore con la guía de Cocina: al bajar,
la flecha **no** apunta al norte ni un momento; abre el mapa: la línea es la de la flecha. 2) Camina 50 yd de lado: la
flecha corrige en 1-3 s y la línea la sigue. 3) /reload ahí mismo: igual. 4) Sigue la flecha por la cresta del sur: si
llegas a las Llanuras Centelleantes, la cresta vale; si topas con pared, `/alfa viaje` y la coordenada para cortarla.
5) En Gadgetzan no sale «Pueblo enemigo».

## Lo que está bien
- La guía: el PNJ, el lugar, la misión, el nivel y la habilidad correctos; el paso del rango ya no sale hecho antes de
  tiempo; el destino de la flecha cae a 0,4 yd del de las bases.
- El plan, con lo que sabe, es coherente: piedra + barco desde Ventormenta (lo que hizo Toxic), nada de volar a un nodo
  que no conoce, desde Nijel regresar en grifo.
- Sin pantalla de carga los Senderos hallan el camino en ~1 s (60 cps) y la flecha lo sigue bien hasta Dirge.
- Hoy, el rastreador y la ficha del mapa dicen la distancia y el tiempo de la flecha (una sola cuenta: `V.UltimaMuestra`).
- Las conversiones mapa ↔ mundo son exactas (la captura da los mismos 4395 yd).

## Para repartir
| Tarea | Área |
|---|---|
| R1: versión del camino y el mapa/minimapa siguiéndola; nada de la red en `V.Trazos` | Mapa + Navegación |
| R2: fuera la red como guía, la entrada sin recorte, franjas al planear, camino en `sigue` | Navegación (Senderos/Seguir) |
| R3: costos de caminata medidos (`tools/andar.py` + medidas en vivo), adiós al atajo del rodeo | Planes / Viaje (Ruta.lua) |
| R4: pendiente en el costo de los Senderos; probar la cresta en el juego | Datos (Senderos) + Toxic |
| R5: seguidor por proyección, 25 yd, alcanzar el camino tardío | Navegación (Seguir) |
| R6: pueblo neutral, rumbo del rastreador, vuelo por sus escalas, «Completa» por nivel | Navegación / Guías |
| R7: `prueba_158_caso_cocina.lua` y la fase `caminar` como arnés de «caminata fiel» | Banco |

Archivos de este análisis: `tools/banco/analisis158_caso_cocina.lua`; `docs/notas-1.5.8/caso/correr.py` (la escena sin
el tope de 300 s), `perfil.py` (alturas de un camino de los Senderos), `elevador.py` (el camino por el Gran Elevador),
`sierra_captura_dirge.jpg` (el camino de la flecha sobre el minimapa del juego). No comparé contra un worktree de la
1.4.6: lo de Polestar sale de sus comentarios de cabecera (`upstream/polestar-0.3.7.2/Polestar/Nav/`).
