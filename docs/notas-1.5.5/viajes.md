# 1.5.5 — Equipo B: viajes sin pendientes

Prueba nueva: `tools/banco/prueba_155_viajes.lua` (9 pasos). `python -I tools/falla_antes.py --ver prueba_155_viajes.lua`:
**falla con HEAD en los pasos 0 a 6** (29 líneas: el directo no existe ni se aprende, sin altura ni área en las paradas,
la facción no se aprende, la caminata no sabe su piso, el vuelo con guion no se anota, el aviso de la flecha no se puede
revisar). En el paso 6 la mitad de «Teletransportes de tu clase» ya pasaba con HEAD (lo conectó la 1.5.1; ahora tiene su
paso). El paso 7 (opacidades) ya pasaba: lo hizo la 1.5.1; queda de guardián. Con lo de ahora: 0 errores (`ALFA_DIST=dist155-b`).

## Qué averigüé y de dónde (solo el juego instalado: `tools/casc.py`, el mapa a pie de `fuentes/senderos/`)

Para leer los nombres solo para revisar (nunca van al paquete) usé un lector de textos de DB2 aparte, en mi carpeta
temporal; lo que viaja en Alfa son números.

- **TaxiNodes** (campos: nombre, Pos[3], …, id, continente, condición, bit, banderas, …, MountCreatureID[Horda, Alianza]):
  - **3361** (isla, (3014, 135, 1161)): montura 263854 **para las dos facciones**, banderas 0 (no sale en los mapas de vuelo).
  - **3260** (Reinos del Este): la misma montura 263854 para las dos, banderas 0; su camino **11512** (de 3260 a 3260) va
    de la parada de la nave de Dalaran (549, 422, z 116) 65 yd al oeste, a z 112: un salto corto de la nave a la torre.
  - 3261/3262 (Kalimdor, caminos 11515/11517 de un nodo a sí mismo): otro paseo con guion, sin relación con las naves.
  - El puerto del este tiene dos maestros de vuelo, uno por facción (3274 Horda, 3275 Alianza).
- **Facción de las naves de la isla (pendiente 2):** el cliente no la dice para el transporte. Lo más cercano: los dos
  nodos que el juego armó junto a ellas (3361 en la isla, 3260 en la parada de Dalaran) llevan la misma montura para
  Horda y Alianza: hechos para las dos. Se quedan de las dos (3) y **Alfa lo aprende** (abajo).
- **Dónde se aborda (pendiente 3):**
  - La parada «del Bosque de Argénteos» de la 1.5.3 está en realidad en el área **Dalaran (279, dentro de las Montañas
    de Alterac)**: en Forever, Dalaran es una ciudad bajo su cúpula y la nave atraca en la torre del norte. El mapa a
    pie tiene ahí un piso a **z 110** (8 yd de la parada, unido a todo el continente); el suelo bajo la parada está a 35.
    Con la altura, Senderos entra por la puerta del sureste de la ciudad y sube a la torre (dibujo revisado: 1462 yd
    desde el oeste, contra 345 yd hasta el suelo de afuera, que no servía).
  - Mulgore: piso a **z 190-191** junto a la parada (z 188); el suelo a 96. Área: **Meseta Miracielos (17045)**.
  - Isla: pisos a 644 y 663 junto a las paradas (área Valanaar, 16638).
  - Barcos (Costasur, puerto de Ventormenta, Tanaris, puerto del este, Auberdine del 11616): la parada está en el agua;
    se aborda en el suelo seco más cercano (el muelle, a 13-17 yd).
  - En `GameObjects.db2` (objetos del cliente) no hay torre ni elevador en esas paradas (solo adornos de la isla); la
    torre sale del terreno y de los edificios que ya lee el mapa a pie.
- **Nombres (pendiente 4):** el área de cada parada sale de los trozos del terreno (MCNK de cada ADT, `AreaTable`
  para saber si es un lugar con nombre propio). En el agua el trozo dice el mar («Bahía de Baradin»), así que se toma el
  del suelo seco: el del punto de abordaje si es un lugar con padre; si no, el más común alrededor (150 y luego 300 yd).
  Salen: Dalaran, Meseta Miracielos, Valanaar, Puerto de Ventormenta (17203), Puerto Polvomecha (16727, el del este),
  Puerto Bonvapor (977), Costasur (271). Junto a los muelles de Auberdine el terreno dice la costa de al lado y no el
  pueblo: esas paradas (las de siempre) no llevan área y siguen con lo aprendido en el muelle (`GetSubZoneText`). La
  parada nueva del 11616 en Auberdine sí lleva la suya (Cabo de la Niebla, 452): revisar en el juego.
- **Puerto del este (pendiente 5):** Senderos lo cubre. Los muelles y sus maestros de vuelo están en la parte grande
  del mapa a pie de los Reinos del Este (la misma que todo el continente); desde el maestro de vuelo al muelle: 106 yd
  por tierra; desde el Lago Bermejo, 5281 yd por tierra (Montañas Crestagrana y Claros del Río, dibujo revisado: nada
  por el mar). Para el equipo C: la búsqueda de la flecha (Lua) de Lago Bermejo al puerto se corta con «lejos» (su tope
  de nodos); el buscador de Python sí lo encuentra. No es de la caminata al barco (corta), sino de «Llévame» a pie de
  muy lejos, donde Ruta usa vuelo y barco antes.
- **El vuelo con guion de la isla (pendiente 6):** TaxiPath **12018** va de 3361 a 3361 con 4 puntos: un aterrizaje de
  ~120 yd que baja de (3077, 248, z 1203) a (3015, 138, 1165), en el maestro de vuelo de los **Pináculos Rohashi**
  (16630), en lo alto de la isla (z 1161; las paradas de las naves están a ~650). **No sube a la isla desde fuera**: es el
  final de un vuelo que el servidor da (un PNJ o una misión; el principio no está en el cliente). Ese pico **no se une a
  pie** con el resto de la isla (el mapa a pie de la isla no tiene camino desde las naves). Así que: Alfa aprende los
  vuelos con guion (abajo); si el juego enseña 3361 en el mapa de vuelo, `Aprende.lua` ya anota el nodo.

## Lo que hice

- **Barco directo Menethil ↔ Auberdine (pendiente 1):**
  - `tools/viajes.py`: lo que reemplaza la ronda ya no se borra: viaja **oculto** (campo 13 = 11167).
  - `motor/Alfa/Viaje/Datos.lua`: lo oculto va a `red.ocultos` (no a `red.transportes`: Ruta no lo ve).
  - `Aprende.lua` (`P.LlegadaRonda`): saliste de un muelle y te paraste en una parada de la ronda que no es la que sigue
    (o ibas en el directo): si hay un barco oculto de tu muelle a este y tardaste menos que la ronda × 0,75, es **el
    directo**: se anota como barco (`V.Anotar("barco", {id = 176310, …})`) y `P.MezclarAprendido` lo vuelve a la red. Si
    no, es la ronda dando la vuelta: su viaje medido y `d.rondas[11167]` confirmada. Parar en Costasur también la
    confirma. Un vuelo de por medio (`m.vuelo`) no cuenta.
  - **Se comparte solo:** al ser un barco anotado, sale por La Jauría (`Alfa_Manada/Viajes.lua`, `1v|b|176310|…`) y por
    los horarios (`Alfa_Mundo/Horarios.lua`). Lo que llega de otros (`V.Anotar(…, true)`) también lo vuelve a la red.
- **Facción (pendiente 2):** `d.facciones[id] = { usa, niega }`. Llegar con una nave la confirma para tu facción; esperar
  quieto en su parada más de dos vueltas sin que te lleve (`P.Negada`), **dos veces**, la cierra a tu facción (si nadie de
  tu facción la usó). Solo en naves de las dos (3).
- **Dónde se aborda (pendiente 3):** `viajes.py` (`abordaje`, con `fuentes/senderos/<mapa>/red.pkl`) mueve cada parada
  nueva al piso de la torre (nave) o al muelle seco (barco) y escribe su **altura** (campos 9-10; los clásicos también:
  el maestro de zepelín de VMaNGOS y el muelle de CMaNGOS). `Ruta.lua` (`lugar`) y `Seguir.lua` (`punto`) la pasan al
  tramo; la flecha ya pedía el camino con `to.z` (`porCamino`): ahora lo tiene.
- **Nombres (pendiente 4):** `viajes.py` (`Areas`) escribe el área (campos 11-12). `Seguir.lua` (`areaDe` →
  `N.Cliente.NombreArea` → `C_Map.GetAreaInfo`): lo aprendido manda, luego el área, luego la zona. También en
  `V.LugaresDeViaje` (name), que leen los horarios (`Alfa_Rutas/Barcos.lua`, sin cambios: ya leía `name`) y los pines
  (`Alfa_Mundo/PinesViaje.lua`, `zona(p)` prefiere `p.name`). Ningún texto en el paquete.
- **Vuelos con guion (pendiente 6):** `Aprende.lua`: perder el control sin haber pedido un vuelo y a los 2 s ir en grifo →
  al aterrizar a ≥ 300 yd se anota como salto (`guion = true`, solo de ida; como los saltos: una vez si el mapa no se une,
  dos si sí).
- **Pendiente 7:** paso propio para `nav.teleports` (un mago con Teletransporte: Ventormenta) y `nav.detourCaption`
  (`Arrow.TomarAviso`/`Arrow.Aviso` expuestos para el banco).
- **Pendiente 8:** ya estaba hecho en la 1.5.1 (las tres tarjetas usan `K.OPACIDAD.tarjeta`, respaldo 0.92); el paso 7
  lo vigila.
- **Formato de `Transportes.lua`:** `tipo;periodo;f;a;b;viaje;vuelta;ronda;za;zb;areaA;areaB;oculto`, todo lo nuevo
  opcional al final (lo vacío del final no se escribe). Sin cambio de esquema.

## Archivos

`tools/viajes.py`, `src/Alfa_Viajes/Transportes.lua` (regenerado), `motor/Alfa/Viaje/Datos.lua`, `Ruta.lua`, `Seguir.lua`,
`Aprende.lua`, `motor/Alfa/Nav/Arrow.lua` (dos funciones para el banco), `src/Alfa_Mundo/PinesViaje.lua`,
`tools/banco/prueba_155_viajes.lua`. Sin textos nuevos (no hay `textos/<loc>/Alfa_1.5.5-viajes.json`) ni ajustes nuevos.
`tools/casc.py` sin cambios.

**Fuera de mi lista (para el coordinador):**
- `tools/huellas.json`: lo reescribe `python -I tools/legal.py --huellas` (solo la huella de Transportes.lua). `LEGAL: 0`.
- `tools/banco/prueba_154_naves.lua` paso 0: Costasur ahora se aborda en el muelle, a 15 yd de donde se queda el barco
  (tolerancia de 2 a 20 yd). Lo que revisa no cambió.
- `tools/guias.py` lee `Transportes.lua` y no sabe del campo `oculto`: si se vuelve a correr, contaría el directo
  176310 como un barco más (solo para estimar tiempos de las guías). Sugerencia: saltar las líneas con 13 campos.

## Escenas viejas (dist155-b)

- prueba_154_naves, prueba_153_zephras, prueba_149_viaje, prueba_149_viaje_borde, prueba_150_flecha,
  prueba_151_navegacion, prueba_150_rutas_sanas, prueba_152_senderos, prueba_149_flecha, prueba_141_viaje: 0 errores.
- Las 76 escenas del banco que nombran N.Viaje / Alfa_Viajes / la flecha / Barcos / PinesViaje / Alerts: 0 errores,
  salvo `prueba_155_senderos.lua` (del equipo C, en curso: 2 errores de Forjaz, nada de mis archivos).
- `tools/serie150.py --solo 3` (serie150_viaje: Horda y Alianza, fases 1 y 2 sobre el mismo BANCO_GUARDADAS, y con
  TomTom): 0 fallas.
- `revisar.py` sin errores, `sin_polestar.py` 0, `legal.py` 0, `globales.py` 0, `latidos.py` 0, `red.py` sin cambios.

## Lo que no se pudo y por qué

- **Saber hoy si el directo de Menethil sigue en el servidor:** el cliente no trae los transportes vivos. Por eso se
  aprende al jugar (y se comparte).
- **La facción de las naves, segura:** el cliente no la dice; los nodos de al lado dicen «las dos». Si el servidor niega
  el paso, Alfa lo aprende tras dos esperas largas (no hay un mensaje del juego que lo diga al instante).
- **De dónde sale el vuelo con guion 12018:** su principio lo da el servidor; el cliente solo trae el aterrizaje.
- **Nombre exacto de la parada nueva de Auberdine (11616):** el terreno dice «costa de al lado»; si el juego dice otra
  cosa al pisarla, lo aprendido manda desde esa vez.

## Para revisar en el juego

1. Desde Entrañas, «Llévame» a la Isla Zephras: la flecha debe entrar a Dalaran por su puerta y llevarte a lo alto de la
   torre donde atraca la nave (no al pie, fuera de la cúpula). La tarjeta debe decir «Dalaran» como salida.
2. En Cima del Trueno, lo mismo hacia la isla: la caminata termina arriba de la torre de Meseta Miracielos.
3. En Menethil, súbete al barco a Auberdine. Si llega sin pasar por Costasur (en ~1,5 min), «Llévame» de Menethil a
   Auberdine debe tomar ese barco directo desde entonces. Si para en Costasur, todo sigue igual.
4. Con un personaje de la Alianza, sube a una nave de la isla y anota si te lleva. Si no te deja (espera dos vueltas en
   lo alto de la torre, dos veces), la ruta de la Alianza dejará de usarla.
5. Abre el mapa: los pines de los muelles nuevos (puerto de Ventormenta, Puerto Polvomecha, Puerto Bonvapor, Costasur)
   deben decir su nombre aunque nunca los hayas pisado. Revisa el de Auberdine del barco de Ventormenta.
6. Si en la isla hay un PNJ o algo que te sube en grifo al pico (los Pináculos Rohashi), úsalo dos veces: «Llévame» a
   ese pico debe usar ese vuelo.

## CHANGELOG

- ES: «Llévame» te lleva a lo alto de la torre donde atracan las naves de la Isla Zephras (en Dalaran y en Mulgore), no al pie.
- EN: "Take me to" now leads you to the top of the tower where the Zephras Isle airships dock (in Dalaran and Mulgore), not to its foot.
- ES: Los muelles nuevos se nombran bien en la flecha y en el mapa aunque nunca los hayas pisado.
- EN: New docks now show their proper name on the arrow and the map even if you have never been there.
- ES: Si el barco directo de Menethil a Auberdine sigue navegando, Alfa lo descubre la primera vez que lo tomas (y se lo cuenta a tu manada).
- EN: If the direct boat from Menethil to Auberdine still sails, Alfa finds out the first time you take it (and tells your pack).
- ES: Alfa aprende si una nave no lleva a los de tu facción, y los vuelos especiales que te suben a lugares sin camino.
- EN: Alfa learns when an airship won't carry your faction, and the special flights that take you to places with no path.
