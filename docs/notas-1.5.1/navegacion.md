# 1.5.1 — Equipo D: navegación y flecha

Prueba nueva: `tools/banco/prueba_151_navegacion.lua` (12 pasos). `python -I tools/falla_antes.py --ver prueba_151_navegacion.lua`
la confirma: **falla con HEAD en los pasos 1 a 10** (15 errores; el 3b es un guardián que con HEAD ya pasaba) y pasa con lo de ahora.

## Bugs arreglados

| # | Qué | Dónde | Paso de la prueba |
|---|---|---|---|
| 1 | «Siguiente lugar» se deshacía a los 0,5 s: `P.Flecha` volvía al primer lugar del área (`G.Destino` da siempre `m.x/m.y`). Ahora, si el destino de la guía es la misma área (`meta.spots == mio.spots`) y ya tiene `spotIndex`, se queda en `spots[spotIndex]`. | `src/Alfa_Rutas/MotorFlecha.lua` (`P.Flecha`) | 1 |
| 2 | `V.Mover` no rehacía la ruta ni TomTom/punto del juego. Ahora marca `S.sucio` si el destino se movió ≥ `V.MOVER_REPLANEA` (25 yd; un lobo que se mueve poco no replanea cada 3 s) y llama `P.AlCambiarDestino(true)` (Puentes: `Pu.AlDia(forzar)`). | `motor/Alfa/Viaje/Viaje.lua`, `Puentes.lua` | 2 |
| 3 | Las búsquedas de Senderos se pisaban. Un solo dueño (la flecha): `V.Sendero(..., op)` / `V.Camino(..., z2, op)` con `op.leer` solo leen lo sabido (lo hallado, los fallos, la que corre) y nunca empiezan búsqueda, ni cargan paquete, ni cambian `V.FuenteCamino`. Caché de las 6 últimas búsquedas hechas (LRU, `hechas`); «la misma pregunta» = misma llegada (celda y `z2`) desde una salida a ≤ 8 celdas (~66 yd): la búsqueda que corre sigue y lo hallado se reusa (desde otra celda: tu punto + su salida + su camino; la flecha avanza por proyección). `V.Trazos` usa `LEER`, manda `z2` y no carga otro continente (sin nada sabido: la red de antes solo si ya está armada, o la recta). | `motor/Alfa/Viaje/Senderos.lua`, `Seguir.lua` (`V.Trazos`) | 3, 3b |
| 4 | El viaje solo avanzaba con la flecha a la vista. Repaso propio en `Seguir.lua` (`V.AlRepaso`): si nadie tomó una muestra en 1,5 s, toma una con `S.sinBuscar` (sin buscar caminos a pie ni sonar; sí `NAV_ARRIVED`, tramos y barcos). | `motor/Alfa/Viaje/Seguir.lua` (final) | 4 |
| 5 | Barcos: `S.salioEn` se marca al alejarte del muelle a bordo (> 60 yd); `X.Riding` es nil hasta entonces y cuenta desde ahí (sale «El barco ya viene» en el muelle y no «¡Tierra a la vista!»). Se guarda en `sigue.salio` para el /reload. | `Seguir.lua` (`S.Apuntar`, `X.Riding`, `guardar/recuperar`) | 5 |
| 6 | `P.version++` (lo aprendido, horarios de la hermandad) ya no planea entero: con el mismo destino `rehacer` (el mismo camino conserva su avance) y `planear` solo borra `S.llego` si cambia el destino. | `Seguir.lua` (`S.Revisar`, `planear`) | 6 |
| 7 | Ajustes muertos conectados: `nav.travel` = solo a pie en la ruta de la flecha (`op.flecha` en `V.Ruta()`); `nav.teleports` = sin hechizos de viaje; `nav.navRouting` = sin Senderos (porCamino y Trazos, derecho a cada parada); `nav.detourCaption` = el aviso «Pueblo enemigo» se queda bajo su tramo toda la caminata (apagado, 8 s como siempre). Los textos de Options ya decían eso: no se tocaron. | `Ruta.lua`, `Seguir.lua`, `Nav/Arrow.lua` (`tomarAviso`) | 7 (travel, navRouting) |
| 8 | «Vuelve a tu cuerpo» (botón del mensaje de Lya, también en su historial) revisa que sigas siendo espíritu. | `src/Alfa_Lya/Muerte.lua` | 8 |
| 9 | Tramo de piedra/hechizo sin usar: si te alejas > 90 yd de su inicio o pasa 1 min con la piedra lista, ese tramo se evita para este destino (`P.Evitar`, como «Saltar este tramo») y se replanea. | `Seguir.lua` (`piedraOlvidada`) | 9 |
| 10 | Menores: avance por proyección sobre el tramo que sigue (no por «el siguiente queda más cerca»: en curvas cerradas apuntaba a través del cerro); un camino no encontrado se vuelve a pedir a los 20 s (`REINTENTO_SIN`); al terminar una búsqueda la flecha pregunta ya también si estaba fuera del camino o en la red de antes. | `Seguir.lua` (`porCamino`, `pasando`), `Senderos.lua` (`alTerminar`) | 10 |

## Rendimiento
- Pedazos de Senderos: al llegar a 64 se olvida la **mitad menos usada** (antes todo); el último pedazo leído se contesta sin buscarlo en la tabla (la mayoría de las lecturas). `Se.medidas.olvidos` las cuenta.
- Destinos sin camino: no se regeneró el paquete con componentes (exige rehacer el formato v4 y el lector; `fuentes/senderos/` sí está en disco, ver pendientes). En su lugar, un fallo «sinCamino» vale 180 s y 36 celdas (~300 yd), y «lejos» 120 s y 30 celdas (antes 30 s y 12 celdas: otra búsqueda de 120 000 nodos cada ~100 yd).

## Mejoras
- Mirar adelante según tu velocidad: un punto del camino se da por alcanzado a 1,4 s de ti (8 a 20 yd; `S.velocidad` de `V.VelocidadAhora`, una vez por segundo).
- Fuera del camino, mientras llega el nuevo, la flecha apunta al punto más cercano del camino de antes (`masCercano`), no derecho a la meta. El camino de antes sigue vivo (doble búfer `S.bufPts/bufPts2`).
- Vuelo contra caminar con el largo real: una caminata sola cuyo camino de Senderos mide > 1,6× la recta (y ≥ 200 yd) se replanea una vez con ese largo (`P.Rodeo` → `q.rodeo` en `Ruta.lua`): si un vuelo gana, la flecha lo dice.
- ETA: un vuelo cuenta desde que despegas (`S.despegue`, al ver `taxi` en un tramo de vuelo), un barco desde que sale (`S.salioEn`). La caminata sigue con `V.Velocidad()` (la aprendida/real de Velocidad.lua); no se cambió a la de acercamiento de `Arrow.NuevaVelocidad` (esa ya la usa la flecha sin ruta).
- Pueblos de la otra facción cuestan 1,5× más en Senderos (bloques de ~33 yd a 110 yd de cada maestro de vuelo de la otra facción de la red; no cuenta si tu salida o llegada está adentro): la flecha los rodea si hay por dónde.

## Visual de la flecha (Nav/Arrow.lua)
- LETRAS con roles del Kit: piel `titulo`/`etiqueta`/`pequeno`; otros `subtitulo`/`etiqueta`. `Arrow.LetraHud(fs, rol)` usa `K.Cara`/`K.Tamano` (crece con «Letra más grande», conserva OUTLINE y sombra); los nombres viejos (`number/body/small`) siguen sirviendo. El tema se vuelve a aplicar con `SETTING_CHANGED` de `nucleo.letra`, `nucleo.letraGrande`, `ui.textSize`, `ui.font`.
  Nota: la distancia de las pieles pasa de 20 a 18 px (rol `titulo`) y la de los demás de 16 a 15 (`subtitulo`); la ETA de los demás sigue en 12.
- El velo del Halo: `Arrow.ColorVelo()` con el token `velo` del Kit (antes café fijo).
- Título de la tarjeta compacta: `K.Encajar` con `cuerpo`→`etiqueta`→`pequeno` antes de cortar con «…».
- Margen de la placa de llegada: 12 (`K.ESP.m`; antes 10). El de la tarjeta de viaje (`TJ_PAD`) se queda en 10: con 12 la compacta pasaba de 57-59 px de alto y fallaba `prueba_140_mundo` paso 69 (aviso del coordinador).
- Opacidad de las tarjetas con `K.OPACIDAD.tarjeta` (placa de llegada, tarjeta de viaje y el aviso de transporte de `Alerts.lua`; respaldo 0.92 sin el Kit). Antes 0.9 / 0.92 / 0.94.

## Para el coordinador
- No toqué `src/Alfa_Mundo/*`: `LineaJuego`/`Trayecto` siguen llamando `V.Trazos()` igual; ahora Trazos solo lee (nada que cambiar allá). Si quieren el camino de tramos futuros con Senderos, tendrían que esperar a que la flecha llegue a ese tramo.
- `V.Sendero` tiene un 9.º parámetro `op` y `V.Camino` un 8.º (`op`), ambos opcionales.
- Sin textos nuevos para el jugador: no hay `textos/<loc>/Alfa_1.5.1-navegacion.json`.

## Escenas viejas corridas (todas en 0 errores con dist151-d)
prueba_150_senderos, prueba_150_rutas_sanas, prueba_150_o3c_rutas, prueba_129_lya, prueba_141_viaje, prueba_141_raton,
prueba_letras, prueba_149_flecha, prueba_149_viaje, prueba_149_viaje_borde, prueba_149_eta, prueba_150_flecha,
prueba_150_o3b_flecha, prueba_150_o3b_way, prueba_150_mundo, prueba_149_b_mundo, prueba_140_mundo, prueba_140_hud y
`tools/serie150.py --dist dist151-d` (9 escenarios, 0 fallas). También: textos.py estado (0 faltan), fabrica.py
(0 cambiadas), revisar.py (sin errores), sin_polestar.py (0), globales.py (0).

Ajustes a escenas viejas:
- `prueba_150_flecha.lua` paso 4 armaba «a bordo» solo con `S.abordoEn`; ahora el viaje cuenta desde `S.salioEn`
  (bug 5, a propósito): la escena pone también `S.salioEn`.
- `prueba_150_senderos.lua` 5b: sin cambios en la escena; lo que se deja para después al entrar («despues») ya no vale
  como fallo más allá de los 30 s de la entrada, y `V.SenderosPendiente` es cierto mientras dura la entrada (la flecha
  vuelve a pedir el camino).
- `Senderos.lua` expone `Se.Fallos()` (solo para depurar en el banco).

## Pendiente
- Componente por celda en el empaquetado (`tools/senderos_empacar.py` + lector en `Senderos.lua`) para responder «sinCamino» al instante: cambia el formato (v5) y pide volver a correr `empacar` y `senderos_revisar.py 0|1 --comparar`; no cupo en esta ronda.
- `nav.teleports` y `nav.detourCaption` sin paso propio en la prueba (cambios de una línea; revisar en el juego).

## Para revisar en el juego
1. Un objetivo de área con varios lugares: clic en la flecha («Siguiente lugar») y esperar unos segundos: debe quedarse en el lugar nuevo, con TomTom/el punto del juego movidos.
2. Una caminata larga (más de 1000 yd) montado: la flecha debe tomar el camino en pocos segundos (no apuntar derecho todo el rato) aunque el mapa del mundo esté abierto con la ruta dibujada.
3. Con la flecha apagada, «Llévame a…» un lugar cercano: al llegar debe decir que la flecha vuelve a la guía.
4. En un muelle esperando el barco: «El barco ya viene» antes de que llegue; ya navegando, la cuenta de «llegas en» desde que zarpa.
5. Apagar «Planear el viaje» y «Caminar por caminos de verdad» en Guía > Flecha y rutas: la flecha apunta derecho y sin vuelos/barcos.
6. «Letra más grande» prendida: la distancia y la meta de la flecha crecen; la tarjeta compacta de viaje no corta títulos medianos.

## CHANGELOG
- ES: «Siguiente lugar» de la flecha ya no regresa solo al primer lugar del área.
- EN: The arrow's "Next spot" no longer jumps back to the first spot of the area.
- ES: La flecha encuentra mucho antes el camino en caminatas largas, aunque tengas el mapa abierto, y no se salta las curvas cerradas.
- EN: The arrow finds the path much sooner on long walks, even with the map open, and no longer skips tight bends.
- ES: Los viajes de «Llévame» terminan al llegar aunque tengas la flecha apagada.
- EN: "Take me" trips now end when you arrive even with the arrow turned off.
- ES: En el muelle, el aviso «El barco ya viene» sale a tiempo y la cuenta del viaje empieza cuando zarpa.
- EN: At the dock, "The boat is coming" shows on time and the trip countdown starts when it sets sail.
- ES: «Planear el viaje», «Teletransportes de tu clase», «Avisar los rodeos» y «Caminar por caminos de verdad» ya hacen lo que dicen.
- EN: "Plan the trip", "Class teleports", "Mention detours" and "Walk real paths" now do what they say.
- ES: Si no usas la piedra de hogar que propone la flecha y te vas caminando, la ruta se rehace sin ella.
- EN: If you skip the suggested hearthstone and walk away, the route is re-planned without it.
- ES: La flecha rodea los pueblos de la otra facción cuando hay por dónde, y elige el vuelo si caminar da mucha vuelta.
- EN: The arrow goes around enemy-faction towns when it can, and picks a flight when walking means a long detour.
- ES: Las letras de la flecha crecen con «Letra más grande».
- EN: The arrow's text grows with "Larger text".

## Segunda ronda (revisión independiente y prueba completa)
- `Senderos.lua`: un camino hallado (o la búsqueda que corre) solo se reusa desde el **mismo piso**: con las dos alturas, a `PISO` (8 yd) o menos; sin ellas, los dos adentro o los dos afuera (`mismaSalida`). Lo hallado caduca a los 120 s (`HECHA_SEG`). Paso 11.
- `Senderos.lua`: la llave de un fallo lleva si se salió de adentro (`...:z2:adentro`) y guarda `z1`. Lo que no tuvo camino desde una cueva o un edificio ya no bloquea al salir. Paso 12.
- `Seguir.lua`: `S.salioEn` se marca solo más allá de `LEAVE` (90 yd) y se borra si vuelves a `BOARD` (60 yd) del muelle. Lo aprendido (`P.version`) ya puede replanear mientras esperas en el muelle (`rehacer`); solo se bloquea con el barco ya en camino. Paso 13.
- `prueba_145_opt` paso 16 («la flecha dejó 313 KB de basura en un minuto») era regresión de `Senderos.lua`:
  - Causa: con la «misma pregunta» por cercanía, la llamada `P.sincrono` de la escena encontraba una búsqueda ya empezada (sin avanzar) y contestaba «buscando». La búsqueda acababa leyendo los pedazos dentro del minuto medido.
  - Arreglo: con `P.sincrono`, la búsqueda que ya corre se termina ahí mismo.
  - Además: el conjunto de pueblos enemigos se arma solo si hay búsqueda de verdad (después de `cercanos`) y se recuerda mientras no cambie (firma de los pueblos que no cuentan).
  - Resultado: 36 KB (tope 60), igual que con HEAD.
- `falla_antes.py` (contra HEAD) da fallas en los pasos 11, 12 y 13. Los problemas de la revisión eran de mi propio diff sin commit, así que HEAD no los tiene: lo que el paso 11 encuentra en HEAD es otra cosa. El paso 12 sí reproduce lo mismo («sigue bloqueado al salir»), igual que el 13.
