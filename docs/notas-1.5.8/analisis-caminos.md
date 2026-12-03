# 1.5.8 — Análisis: caminos a pie (Senderos, la flecha y la línea punteada)

Área **caminos** (build `dist158-caminos`). Solo análisis: no se tocó `src/`, `motor/` ni `tools/` salvo la escena nueva
`tools/banco/analisis158_caminos_recalcular.lua`; los scripts de medición están en `docs/notas-1.5.8/caminos/`.

## Resumen

1. **El mapa a pie es bueno; lo que falla es cómo se busca y lo que se enseña mientras.** Sin tope de nodos, Senderos da
   caminos tan buenos o mejores que la 1.4.6 (Revolcafango→Gadgetzan 4 415 yd contra 4 482 de Polestar_Nav), pero el
   A* plano sobre celdas de 8,33 yd no escala: en caminatas de 3 500-6 000 yd solo el **23 %** sale directo; el resto cae
   al «corredor» o a la red de antes (bots de CMaNGOS), que tiene huecos (el Gran Elevador) y da vueltas de 20-30 km.
2. **La línea del mapa se queda pegada al primer camino** (Trayecto mira la identidad de `S.camino`, que Seguir reusa):
   tras un /reload dibuja la vuelta de 30 km de la red mientras la flecha ya sigue los 4 395 yd buenos (las capturas 5 y 6).
3. **En Ventormenta (donde estaba Toxic) el 80 % de los caminos dentro de la ciudad van por el suelo escondido bajo las
   calles** (z 59): líneas casi rectas a través de casas y canales. En Forjaz 6 PNJ (el instructor de Cocina entre ellos)
   no tienen camino; en Entrañas el 13-19 % termina en las ruinas de arriba.
4. **Al recalcular, la flecha te regresa a donde empezó la búsqueda** (reusa el camino viejo con una recta a su salida) y
   tras cada pantalla de carga sigue 30 s la red de antes. Mientras busca (2-20 s en caminatas largas) apunta derecho.
5. **Propuesta:** arreglos chicos ya (línea, suelo escondido, regreso, red de antes) y, de raíz, **Senderos por capas
   (HPA\*)**: un grafo de «puertas» entre pedazos hecho en `tools/` (+15 % de tamaño) para que toda caminata tenga camino
   bueno en < 1 s, con su forma dibujada al instante y la red de antes fuera.

## Cómo se midió

- **Calidad** (`caminos/calidad.py`): 900 pares origen-destino reales (lugares de los datos propios: maestros de vuelo,
  muelles, posadas, entradas de mazmorra, instructores, comerciantes, posaderos, banqueros y los 2 000+ puntos de paso de
  las guías de `tools/guias_caminos.json`), 90 por franja de distancia en recta (100-400, 400-1000, 1000-2000, 2000-3500,
  3500-6000 yd) en cada continente, más 16 casos (Toxic y el coordinador). Cada par con el **buscador del juego tal cual**
  (`motor/Alfa/Viaje/Senderos.lua` en Lua 5.1 con lupa, los paquetes `src/Alfa_Senderos_*` de la 1.5.7, tope de 120 000
  nodos, prisa, corredor) y la red de antes armada como en el juego (`caminos/arnes.py`: `Datos.lua` V.Camino sobre
  `Alfa_Viajes/Caminos.lua`). Para comparar: el mismo buscador **sin tope** (lo mejor que da el mapa) y la red de bots.
- **Tiempos** (`caminos/tiempos.py`): la búsqueda cuadro a cuadro a 60 fps con el **reloj de verdad** para el presupuesto
  (`B.Despues(0)` = el cuadro que sigue; `N.Tarea` de 8 ms con 0, 5 y 7 ms ya gastados por otros), la flecha preguntando
  como en `Seguir.lua` (al empezar, cada 2 s y al terminar una búsqueda). 52 pares (16 casos + 36 de 1000-6000 yd).
  Contra la **1.5.6** (`git show v1.5.6` de `Senderos.lua` y su paquete) y la **1.4.6**: Polestar_Nav de
  `upstream/polestar-0.3.7.2` (`caminos/polestar_arnes.py`), que es exactamente lo que viajaba en `Alfa_Nav` de la 1.4.6
  (`v1.4.6:tools/alfa.json` upstream 0.3.7.2; `v1.4.6:tools/parches.py` no toca `Walk/Follow/Routing`). No hizo falta
  armar un worktree: `upstream/` no está en git y los archivos se leen tal cual, sin copiar nada al proyecto.
- **En el banco** (`tools/banco/analisis158_caminos_recalcular.lua`, `BANCO_FIEL=1`, reloj fiel, cuadros de 1/60 s,
  `debugprofilestop` real; la base es la de `analisis158_envivo_caminar.lua`): casos `mapa`, `salida`, `corredor`,
  `oscila`, `ventormenta`.
  `ALFA_DIST=dist158-caminos BANCO_FIEL=1 CAMINOS_CASO=todos python -I tools/escena.py analisis158_caminos_recalcular.lua`
- **Capitales** (`caminos/capitales.py`): a cada instructor, comerciante, banquero y posadero de las 6 capitales (579 PNJ)
  desde afuera y desde adentro, con «adentro» como lo da `IsIndoors()` (Forjaz y Entrañas, bajo techo; las demás, no) y
  sin tu altura (Forever no la da: `V.Altura()` es nil, `motor/Alfa/Viaje/Velocidad.lua:153`).
- Lua 5.1 de lupa en **esta PC (la de Toxic)**; el Lua del juego comparte el hilo con el juego: las cifras de tiempo son
  un piso. A 30 fps, todo lo que va «por cuadro» tarda el doble.

## El caso del coordinador: Revolcafango 65.5, 66.6 → Dirge Hojágil (capturas 5 y 6)

| Qué | Lo que sale | De dónde |
|---|---|---|
| Recta | 2 860 yd | — |
| **Senderos** | **4 415 yd (1,54×)**: oeste a Los Baldíos, al sur por el **Gran Elevador**, Las Mil Agujas, Tanaris. 31 415 nodos, sin corredor, **1,7-2,0 s** a 60 fps (3,6 s con otros 7 ms) | `caso_tanaris.py`, `tiempos.json` |
| La flecha de la captura «4395 yd · ≈ 10 min a pie» | Es lo que **queda por ese camino de Senderos** (4 395 / 7 yd/s = 10,5 min) | banco caso `mapa`: 4 408 yd |
| **La red de antes** (bots) | **30 855 yd (10,8×)**: norte por Los Baldíos hasta Durotar, Sierra Espolón, Desolace, Feralas, entra a Las Mil Agujas por el oeste y llega a Tanaris. La red **no tiene el Gran Elevador**: entre Los Baldíos/Revolcafango y Las Mil Agujas/Tanaris da la vuelta por Feralas (24-31 km en los pares de la muestra que cruzan por ahí) | `arnes.py` `Red.camino`; `huecos_red.py` |
| La línea punteada de la captura | **Es la red de antes**, no lo que sigue la flecha | banco caso `mapa` |
| 1.4.6 (Polestar_Nav) | 4 482 yd en 3,1-3,8 s; su forma (puertas entre pedazos) en 6 cuadros | `forma_polestar.py` |

**Por qué la línea es la red y la flecha Senderos** (reproducido en el banco, caso `mapa`, tras un /reload):

| t | Flecha | Línea del mapa |
|---|---|---|
| 0-8,5 s | derecho (la red se arma en pedazos y Senderos espera su franja 8 s) | la red de antes: 29 982 yd |
| 8,5 s | **sigue la red** (29 981 yd): en los primeros 30 s tras entrar la búsqueda se corta a 2 500 nodos («despues») | la red (igual a la flecha) |
| 35,2 s | **Senderos, 4 408 yd** | **sigue la red, 29 982 yd, hasta el final (50 s)** |

Sin /reload (`mapa2`): 2,4 s con la flecha derecho y la red dibujada, luego las dos en Senderos. Vecinos: Theramore →
Gadgetzan 4 989 yd (Senderos, 3,9 s); Gran Elevador → Gadgetzan 3 882 yd (1,0 s); Mil Agujas → Gadgetzan 1,1-4,0 km
(0,2-1,0 s). **Desde más al norte ya no**: Campamento Revolcafango (46, 22) → Gadgetzan llega al tope, el corredor sigue
la vuelta de la red y da **23 311 yd** (lo bueno: 6 291; Polestar 6 559 en 4,3 s); Encrucijada → Gadgetzan 19 587 yd
(bueno 8 224); Trinquete → Gadgetzan 20 993 (bueno 8 419). En la captura la línea parece no llegar a Tanaris; la red sí
termina en Dirge (sus últimos puntos: (−5477, −2994) → (−6993, −3720) → Dirge): no lo pude confirmar con la imagen.

---

## Causas raíz (de más a menos peso en lo que ve Toxic)

### C1. La búsqueda es plana (A* sobre celdas de 8,33 yd) y tiene tope: las caminatas largas no tienen camino bueno

**Evidencia** (`calidad.json`, 900 pares; «exceso» = lo que camina la flecha / lo mejor conocido, el mínimo entre Senderos
sin tope y la red de bots):

| Recta | Senderos directo | Corredor | Red: «lejos» | Red: sin camino | ms CPU med / p90 | Nodos med / p90 |
|---|---|---|---|---|---|---|
| 100-400 yd | 180 (100 %) | 0 | 0 | 0 | 12 / 32 | 123 / 1 249 |
| 400-1000 | 173 (96 %) | 0 | 6 | 1 | 33 / 335 | 1 569 / 29 335 |
| 1000-2000 | 161 (89 %) | 7 | 6 | 6 | 173 / 1 231 | 12 759 / 95 456 |
| 2000-3500 | **114 (63 %)** | 46 | 17 | 3 | 1 008 / 2 020 | 72 795 / 151 033 |
| 3500-6000 | **42 (23 %)** | **84** | **42** | 12 | 1 797 / 2 983 | 143 185 / 240 002 |

- Los 71 «lejos» **todos tienen camino sin tope**, pero piden una mediana de **266 378 nodos** (máximo 5,4 millones): el
  tope de 120 000 (`Senderos.lua:60`) los corta.
- El corredor (`Senderos.lua:876-906`, `1072-1082`) sale en promedio 1,10× lo mejor (p90 1,40; máx 3,45); la red por
  «lejos», 1,11× (p90 1,49; máx **5,16**: Tanaris → Mil Agujas 31 693 yd contra 6 137).
- **Tiempo** (60 fps, `tiempos.json`):

| Versión | Hasta tener camino: mediana / p90 / máx | Lo que sigue la flecha (52 pares) | Peor cuadro |
|---|---|---|---|
| 1.5.7, nadie más gasta | 2,2 / 8,4 / 10,7 s | 35 Senderos, 13 corredor, 4 red | 9,5 ms med, 25 ms máx |
| 1.5.7, otros 5 ms | 2,3 / 8,7 / 11,0 s | igual | — |
| 1.5.7, otros 7 ms | 4,4 / **16,4** / **20,5** s | igual | — |
| 1.5.6 (presupuesto propio) | 2,4 / 22,3 / 135 s; **9 de 52 nunca** | 34 / 5 / 4 | 12 ms med, 80 máx |
| 1.4.6 (Polestar_Nav, HPA\*) | 3,7 / 6,8 / 10,8 s; **51 de 52 con su camino bueno** | — | ~4 ms promedio |

  Por franja, 1.5.7 en 3500-6000 yd: 7,4 s (15 s con otros 7 ms); 1.4.6: 5,6 s. La 1.4.6 es más lenta en lo corto
  (1-3 s) pero acota lo largo y **siempre** da el camino bueno; además dibujaba su forma (las puertas entre pedazos,
  `Path.FindCoarse`) en 6-38 cuadros (0,1-0,6 s). Eso es el «caminabas 1 o 2 segundos y ¡pum!» que recuerda Toxic.
- **Qué ve el jugador:** mientras busca, la flecha apunta derecho (`V.Camino` → «preparando», `Senderos.lua:1491`) y el
  mapa dibuja la red de antes (`op.leer`, `:1493-1495`); al terminar, en una de cada tres caminatas de más de 2 km, un
  rodeo (corredor) o la vuelta de la red.
- **Por qué:** un A* sobre la rejilla fina revisa el área que encierra el rodeo; un rodeo de 1,5× en 4 km son cientos de
  miles de celdas. `W_LARGA = 1.0` (`:58`) lo hace más exacto, no más chico. `POR_CUADRO = 400` (`:66`) además lo limita a
  24 000 nodos/s a 60 fps aunque sobre presupuesto.

### C2. La red de antes (bots de CMaNGOS) como respaldo y como corredor: tiene huecos y da vueltas enormes

- En 137 de 816 pares (17 %) la red mide **más del doble** que el mapa a pie: ciudades (Ventormenta 18, Entrañas 20+,
  Orgrimmar 14: la red casi no tiene puntos adentro) y el **sur de Kalimdor** (Los Baldíos/Revolcafango ↔ Las Mil
  Agujas/Tanaris: 24-31 km contra 4-9 km; no conoce el Gran Elevador, que Senderos sí une desde `Alfa_Viajes/Elevadores.lua`).
- El **corredor** usa ese camino como guía y como estimación («lo que falta por la red», `estima`, `:913-919`): si la red
  da la vuelta por Feralas, el corredor también (Campamento Revolcafango → Gadgetzan 23 311 yd = 3,7× lo bueno).
- La red va de ti **en recta** al punto de bots más cercano (`Datos.lua:485-486`, `masCerca`), aunque esté detrás o tras
  una pared.
- **Qué ve el jugador:** la vuelta enorme de la captura, en el mapa siempre que Senderos busca y en la flecha cuando falla.

### C3. La línea del mapa se queda con el primer camino de la caminata

- `Seguir.lua:732-733`: cada camino nuevo se escribe en **la misma tabla** (`ca = S.bufCa or {}`), con sus puntos nuevos.
- `src/Alfa_Mundo/Trayecto.lua:360-366` y `:422`: la ruta del mapa solo se vuelve a leer si cambia la versión del plan, el
  tramo o **la identidad de `S.camino`** (el comentario dice «una tabla nueva cada vez», 1.5.6 R5/C1); con `S.camino` ya
  puesto, `aPie` es falso y no se mira cada 2 s.
- Resultado: **todo camino que reemplaza a otro dentro de la misma caminata no llega al mapa**: la red → Senderos
  (tras /reload o tras un «lejos» que se vuelve a pedir), y cada camino nuevo tras salirte (caso `salida`, t = 8,5 s:
  «línea del mapa: otra»). Lo dibujado y la flecha dicen cosas distintas hasta que cambia el plan.
- Desde la 1.5.6 (cuando Trayecto dejó de rearmar la ruta cada 2 s). Banco: caso `mapa` (35 s → 50 s con la línea en la
  red y la flecha en Senderos).

### C4. Los 30 s tras cada pantalla de carga: la red de antes

- `Senderos.lua:61` (`TOPE_ENTRANDO = 2500`) y `:1415`: en los 30 s tras `PLAYER_ENTERING_WORLD` (entrar, /reload,
  salir de una mazmorra, un portal, un barco a otro continente) una búsqueda se corta a 2 500 nodos → «despues» → la red.
  2 500 nodos alcanzan para la mitad de las caminatas de 400-1000 yd y casi ninguna de más de 1 km (tabla de C1).
- Antes, 8 s con la flecha derecho (la red se arma en pedazos; la franja espera `ESPERA_ENTRAR`). Banco, caso `mapa`:
  8,5 s derecho, 27 s por la red (29 981 yd) y luego Senderos (con la línea pegada en la red, C3).

### C5. Pisos en las ciudades sin tu altura ni la del destino

Forever no da tu altura y los PNJ de los datos no traen la suya en los continentes (`DatosPropios.lua:827-845`: «mapa,
x, y, radio,, zona», la z vacía). El buscador escoge el piso de salida con `IsIndoors()` y, en la llegada, acepta **cualquier piso**
(`cercanos`, `Senderos.lua:686-723`; `buscar`, `:994-1017`).

| Capital | Desde | PNJ | Mal |
|---|---|---|---|
| **Ventormenta** | adentro (calles: `IsIndoors()` falso) | 122 | **98 (80 %) por el suelo escondido** bajo la ciudad (z < 75) |
| Ventormenta | afuera | 122 | 0 (118 por las calles); 1 sin camino |
| **Forjaz** | afuera y adentro | 106 | **6 sin camino** → la red: 5125, 5133, 5152, **5159 (instructor de Cocina)**, 5160, 5170 |
| **Entrañas** | afuera / adentro | 89 | **17 / 12 terminan en las ruinas de arriba** (z > 0) del PNJ (z ≈ −60); 12-15 nadan en los canales |
| Orgrimmar, Cima del Trueno, Darnassus | — | 262 | sin camino 0 |

- **Ventormenta:** afuera, el piso «que no es edificio» es el terreno escondido bajo las calles (zona 9). El arreglo de
  la 1.5.5 (`b.otroPiso`, `:1010-1017`) solo entra si la salida y la llegada **no** comparten zona; pero bajo el destino
  también hay suelo escondido de la zona 9, así que el camino se hace entero por abajo: una diagonal casi recta a través
  de casas y canales. Banco, caso `ventormenta`: Distrito de Mercaderes → instructor de Cocina (5482), 258 yd por la
  capa 0, z = 59 (la celda tiene 59, 92 y 100). **Es donde estaba Toxic** (Cocina, Ventormenta).
- **Forjaz:** la celda del PNJ solo tiene un nodo de una zona chica aislada (la montaña de arriba, `zona=5`, sin el piso
  de adentro): «sin camino» al instante y la flecha sigue la red.
- **Entrañas:** sin la altura del PNJ, la búsqueda acaba en el piso que alcanza primero; si es la superficie, la flecha
  dice «llegaste» en las ruinas, 115 yd arriba (`pisos.py`: Rémol → Eunice Burch, 748 yd, capa 3, z = 55; ella está a −60).

### C6. Al recalcular, la flecha te regresa a donde empezó la búsqueda (y tarda en volver a buscar)

- `V.Sendero` reusa un camino hallado si la nueva salida está a ≤ 8 celdas (66 yd, `CERCA_SALIDA`, `:799`) de la de
  antes y tiene < 120 s (`HECHA_SEG`, `:1340`): `desde()` (`:1349-1358`) **le pone una recta de ti a su salida vieja**.
- Banco, caso `salida` (Villadorada → Abadía, te sales a los 2 s): a los 8,5 s (45 yd fuera, `FUERA`, `Seguir.lua:508`)
  el «camino nuevo» empieza en ti y va **al punto donde empezaste**; la flecha te regresa ~45 yd y retomas el camino a los
  ~17 s. Caso `oscila`: el primer camino llega a los 2,4 s empezando 16 yd **atrás** (mientras buscaba, la flecha derecho
  te llevó por otro lado): la flecha da la vuelta (144°).
- Si te sales lejos de la salida (> 66 yd) se busca todo otra vez: en una caminata larga, otros 8-20 s con la flecha al
  punto más cercano del camino viejo (`masCercano`, `:555`), y puede acabar en corredor o red (C1, C2).
- Banco, caso `corredor`: el camino del corredor (23 338 yd, 5,3× la recta) dispara el «rodeo» (`P.AlCaminoNuevo`,
  `Seguir.lua:580-590`), el plan se rehace y **la búsqueda vuelve a empezar**: 11,3 s + 11,5 s con la flecha derecho.
- `FUERA` es 45 yd (la 1.4.6 usaba 25, `STRAY` de Polestar `Walk.lua`); no hay mejora periódica del camino al caminar.

### C7. Tirones: leer un pedazo no se puede partir

- Leer un pedazo del mapa (base64 de 4 096 celdas y sus registros, `leer`, `Senderos.lua:385-515`) cuesta 1,1 ms de
  mediana, 2,7 ms p90 y hasta **12-20 ms** (`pisos.py`, 200 pedazos al azar por continente). Con 3 ms de presupuesto,
  `cederAntesDeLeer` (`:753`) cede si ya va a la mitad, pero el pedazo mismo no se parte: el peor cuadro de la búsqueda fue
  9,5 ms de mediana y hasta 25-29 ms (`tiempos.json`, `peor`). No cambia los caminos, pero es la regla «sin tirones».

### C8. Nadar sin límite

- El 24 % de los caminos (194 de 807) nadan algo: mediana ~33 yd, p90 ~230 yd; el peor, **~3,8 km de mar** (Frondavil →
  Teldrassil). «A nado» cuesta 3 por yarda (`COSTO`, `:68`) sin tope de tramo; en Entrañas, los canales (C5).

---

## Por qué el banco no lo vio, y cómo lo ve

| Lo que no vio | Por qué | Cómo se ve |
|---|---|---|
| C1 tiempo | Sin `BANCO_FIEL`, `debugprofilestop()` = 0: cada pedazo hace 400 nodos y `RUN_TIMERS` avanza 1 s por pedazo; las pruebas esperan «hasta que termine» (600 vueltas) y miran que haya puntos, no cuánto tarda en cuadros | `tiempos.py` (cuadros de 1/fps, reloj real, `N.Tarea` con otros) o el patrón de `analisis158_envivo_caminar.lua` |
| C1/C2 calidad | `senderos_revisar.py --comparar` mide **tramos sueltos de la red de bots** (de un punto al siguiente: mediana 489 yd), nunca una caminata de 3-6 km ni un hueco de la red; las pruebas de Senderos usan rutas cortas o ya conocidas | `calidad.py`: 900 pares reales por distancia contra «sin tope» y la red |
| C3 | Las pruebas miran la línea al primer camino; ninguna cambia `S.camino` dentro de la misma caminata | banco caso `mapa` (/reload + caminata larga) y `salida` |
| C4 | Las escenas adelantan `NOW` 40-120 s tras entrar «para que las búsquedas vayan enteras» | caso `mapa` con `FIRE_EVENT("PLAYER_ENTERING_WORLD")` |
| C5 | `prueba_155_senderos` paso 5b da **altura 75** en la calle: el juego nunca la da; ninguna prueba camina de un punto de la ciudad a otro de la ciudad | `capitales.py`; banco caso `ventormenta` |
| C6 | El jugador del banco se teletransporta entre muestras; nadie mide hacia dónde apunta la flecha al salirse | casos `salida` y `oscila` (lo que falta por el camino bueno no debe subir) |

## Propuesta de rediseño

### Fase 0 (1.5.8, chico y de mucho efecto)

1. **La línea del mapa = la flecha** (C3). `Seguir.lua` `porCamino`: `S.caminoVer = (S.caminoVer or 0) + 1` cada vez que
   pone puntos nuevos; `Trayecto.lua` `firmaRuta` lo devuelve en vez de `S.camino`. Mientras no hay camino de Senderos,
   **no dibujar la red de antes** como ruta (`V.Trazos`, `Seguir.lua:1283-1287`): nada o una recta tenue «buscando el
   camino…». Prueba: caso `mapa` (falla hoy: «otra» de 35 s a 50 s) y `salida`.
2. **Nunca de regreso a la salida vieja** (C6). En `desde()` (`Senderos.lua:1349`) no anteponer tu punto a su salida:
   unir con el punto del camino **más adelante** de tu proyección (como `masCercano` + `pasando`), o buscar de nuevo si
   quedas a más de `FUERA`. `FUERA` a 25-30 yd con 2 muestras de margen. Prueba: caso `salida` (lo que falta por el camino
   bueno no sube más de 5 yd siguiendo la flecha) y `oscila` (cero vueltas > 120° fuera de un desvío).
3. **El suelo escondido nunca es salida ni llegada** (C5). En `tools/senderos_empacar.py`: marcar las zonas «escondidas»
   (todos sus nodos con un piso de edificio encima y sin lados al exterior; la zona 9 de Ventormenta) y escribirlas en
   `SenderosPartes.lua` (`AlfaSenderos.ESCONDIDAS[mapa] = { [zona] = true }`); `cercanos` las salta. Prueba: `capitales.py`
   Ventormenta adentro 0 de 122 por abajo (hoy 98); banco caso `ventormenta` (z ≠ 59).
4. **La altura del destino** (C5). `tools/datos.py`: guardar la z de los PNJ y objetos cuya celda de Senderos tiene más
   de un piso (las ciudades; es una coordenada, no texto: cabe en `docs/LEGAL.md`). `AD.Lugares` ya lee el 5.º número
   (`DatosPropios.lua:839-842`); `MotorFlecha`/`V.Destino` deben pasarla como `z`. Prueba: Entrañas 0 de 89 en la superficie.
5. **Forjaz** (C5). En `cercanos` para la llegada: si la celda solo tiene nodos de una zona chica (< 200 nodos o que no es
   la de ningún lugar de salida), seguir con los anillos (hasta 6) buscando nodos de la zona grande. Revisar en
   `tools/senderos_celdas.py` por qué los cuartos de esos 6 PNJ no tienen piso (¿un modelo M2 tapa el piso?). Prueba: 0
   sin camino en Forjaz.
6. **Fuera la red de antes como «camino» largo** (C2, C4): `TOPE_ENTRANDO` fuera (tras una carga, la flecha espera la
   franja y busca entero); el corredor no se arma si la red mide más de 1,6× la recta (sus huecos), y una red así nunca se
   sigue ni se dibuja: flecha derecho con «buscando un camino largo» hasta que Senderos termine.

Con la Fase 0, en la muestra: Ventormenta y Forjaz quedan bien; la captura 5/6 ya no pasa; las caminatas de 3-6 km
siguen tardando 7-20 s (eso es la Fase 1).

### Fase 1 (de raíz): Senderos por capas (HPA\*)

La idea (no el código) de Polestar_Nav/Shortest Path Forever, sobre **nuestro** mapa a pie:

- **Datos (tools/, una vez):** el pedazo (533 yd, 64×64 celdas) es el grupo. Las **puertas** son los tramos seguidos de
  lados que cruzan el borde entre dos pedazos, por pareja de pisos, partidos cada 16 celdas (una celda representante).
  Dentro de cada pedazo, Dijkstra desde cada puerta con **el mismo costo del juego** (`COSTO`, diagonal, a nado) → el
  costo puerta-puerta (yardas, 2 bytes). Los elevadores, como lados del grafo de arriba. Medido sobre los Senderos de hoy
  (`caminos/puertas.py`): **Reinos del Este 10 620 puertas, 305 000 pares (0,61 MB); Kalimdor 13 810 puertas, 370 000
  pares (0,74 MB)**: +13-15 % sobre los paquetes de hoy, en las mismas franjas (`Grafo<m>_<k>.lua` junto a `Mapa<m>_<k>.lua`).
- **En el juego** (`motor/Alfa/Viaje/SenderosGrafo.lua`, nuevo; `Senderos.lua` queda para lo de adentro de un pedazo):
  1. Salida y llegada: un A* chico dentro de su pedazo (≤ 4 096 celdas por piso) hasta sus puertas.
  2. A* sobre las puertas (decenas de miles de nodos por continente; una caminata de 6 km toca unos miles): decenas de ms,
     en pedazos de `N.Tarea`.
  3. **La forma** (la cadena de puertas) se dibuja y la flecha apunta a la primera puerta **al instante**.
  4. Se refina el camino fino pedazo por pedazo, primero los dos que tienes delante (lo que la flecha necesita) y luego el
     resto para la línea; cada pedazo es acotado.
  - Sin `TOPE`, `W_LARGA`, corredor, `TOPE_ENTRANDO` ni «despues». La red de antes solo sin paquete.
- **Recalcular** (`Seguir.lua`): con la forma barata, al salirte (25 yd, 1 s) se rehace desde tu nodo y se refina lo de
  delante; cada ~5 s caminando se revisa la forma y se cambia solo si ahorra ≥ 10 % y ≥ 50 yd (sin oscilar); el camino
  nunca te manda atrás de tu avance.
- **Pisos:** «piso seguido» (idea de Polestar): Seguir guarda tu nodo (R, C, capa) y lo pasa a la vecina unida cuando te
  mueves (≤ 4 por segundo); al empezar, `IsIndoors()` + sin zonas escondidas + la zona grande.
- **Pedazos sin tirones:** leer un pedazo en partes que ceden (cada 512 celdas), o guardar la capa 0 ya en bytes.
- **Nado:** tramo a nado de más de ~100 yd seguidas con costo alto (o cortado si hay barco), para no cruzar el mar.

### Cómo se prueba que en el juego sí funciona

1. `prueba_158_caminos_calidad` (banco o herramienta, en `prueba.py`): 300 pares de `calidad.py` (incluye 3-6 km):
   0 «lejos», 0 corredor, 0 red con paquete; largo / sin tope ≤ 1,05 en el p95.
2. `prueba_158_caminos_tiempo` (`BANCO_FIEL=1`, reloj fiel, 30 fps, otros 6 ms por cuadro): primera dirección ≤ 0,5 s,
   camino entero ≤ 2 s en caminatas de 6 km; peor cuadro de Senderos ≤ 4 ms.
3. Los casos de `analisis158_caminos_recalcular.lua` como pruebas: `mapa` (línea = flecha siempre que haya camino),
   `salida`/`oscila` (nunca atrás), `ventormenta` (z ≠ 59), y `capitales.py` (Ventormenta 0 por abajo, Forjaz 0 sin
   camino, Entrañas 0 en la superficie).
4. `senderos_revisar.py --comparar` se queda para los tramos de los bots y se le suma `--largas` (los pares de `calidad.py`).
5. **En el juego, con Toxic** (`/alfa viaje` debe decir fuente, nodos, ms y si es la forma o el camino fino):
   Revolcafango 65.5,66.6 → Dirge tras un /reload; Campamento Revolcafango → Gadgetzan; Mercaderes → instructor de
   Cocina de Ventormenta; Gran Fundición → instructor de Cocina de Forjaz; Rémol → Eunice Burch (Entrañas); salirse 30 yd
   del camino al empezar una caminata y ver que la flecha no regresa.

## Lo que está bien

- **El mapa a pie mismo.** Sin tope, Senderos iguala o gana a Polestar_Nav: Revolcafango → Gadgetzan 4 415 / 4 482;
  Campamento → Gadgetzan 6 291 / 6 559; Encrucijada → Gadgetzan 8 224 / 8 993; une el Gran Elevador, puentes, puertas.
- Caminatas cortas: de 100 a 1 000 yd, 96-100 % directo, lo mismo que lo mejor conocido, 12-33 ms de CPU (mediana).
- El presupuesto compartido (`N.Tarea`, 1.5.7) funciona: con 5 ms de otros, mismos tiempos que sin nada.
- El arreglo de la 1.5.7 («hecha» al final) funciona: la 1.5.6 nunca terminaba 9 de 52 caminatas.
- Las zonas unidas (`mismaZona`) dicen «sin camino» al instante cuando de verdad no lo hay (Teldrassil, Dalaran).
- Una vez con camino, seguirlo es estable: caso `oscila`, 1 búsqueda y ninguna vuelta en 90 s.

## Para repartir

| Qué | A quién |
|---|---|
| C3 la línea del mapa (`Trayecto.lua` firma; no dibujar la red mientras busca) | mapa / Mundo |
| C5 la z de PNJ y objetos en `tools/datos.py`, `AD.Lugares` → `V.Destino` | datos |
| C6 política de recalcular en `Seguir.lua` (`FUERA`, unir adelante, rehacer el plan sin tirar el camino: caso `corredor`) | navegación / envivo |
| El planificador (`Ruta.lua`) cuenta caminar como recta ×1,25: Revolcafango → Gadgetzan es 1,54×, Campamento 1,43× (sin tope); con la Fase 1 puede pedir la forma (barata) en vez de la recta | navegación |
| La red de antes: si se queda como último recurso, que conozca los elevadores (`Elevadores.lua`) o que no se use para rutas de más de 1,6× la recta | navegación |
| La guía de Cocina 225 manda a Gadgetzan (Dirge, «Sorpresa de almejate»: es lo correcto en Classic); para un humano en Ventormenta son 4-9 km: ¿vuelo a Gadgetzan en vez de caminar? | guías / oficios |
| El análisis de `envivo` (`analisis158_envivo_caminar.lua`) mide lo mismo caminando: cruzar cifras de C3, C4 y C6 | envivo |

## Archivos

- `docs/notas-1.5.8/caminos/`: `arnes.py` (Senderos en lupa + la red de antes), `polestar_arnes.py` (la 1.4.6),
  `calidad.py` → `calidad.json`, `resumen_calidad.py`, `resumen2.py`, `huecos_red.py`, `tiempos.py` → `tiempos.json`,
  `resumen_tiempos.py`, `caso_tanaris.py`, `capitales.py` → `capitales.json`, `pisos.py`, `pisos2.py`, `puertas.py`,
  `forma_polestar.py`, `escena_corredor.txt`, `escena_oscila.txt`.
- `tools/banco/analisis158_caminos_recalcular.lua` (casos `mapa`, `salida`, `corredor`, `oscila`, `ventormenta`).
