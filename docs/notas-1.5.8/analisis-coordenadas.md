# 1.5.8 — Análisis «coordenadas»: ¿el destino o la posición están mal?

Solo análisis: no se tocó `src/`, `motor/` ni `tools/` (salvo las escenas nuevas
`tools/banco/analisis158_coordenadas_*.lua`). Build en `dist158-coordenadas`. Los scripts de medición están en
`docs/notas-1.5.8/coordenadas/` (leen el juego instalado con `tools/casc.py` y los WTF de Toxic, **solo leer**;
no guardan tablas del juego, solo imprimen números).

## Resumen

1. **Las conversiones están bien, al centímetro.** Los 60 mapas del juego tienen **una sola** asignación mapa↔mundo
   (`UiMapAssignment` del cliente) y `tools/mapas.json` coincide con ella **0,00 yd** en todos, ciudades incluidas. Lo
   único que se pierde es el redondeo a 0,1 (≤ 6 yd en Los Baldíos, ≤ 1 yd en ciudades).
2. **Los lugares de lo clásico son los de Forever**: maestros de vuelo (63, mediana 0,04 yd; Ventormenta 13,6 yd),
   posadas (42, 0,0 yd), portales (38, 0,0 yd), muelles (30, 5–28 yd), los 16 comerciantes que Toxic abrió (1–6 yd).
   «Me manda a sitios donde no es» **no** viene de coordenadas mal: viene de **a quién** se elige y **por dónde**.
3. **Sí manda a sitios donde no es**: el paso «entrena tu clase» elige al instructor más cercano **sin mirar el
   bando**. Un guerrero de la Alianza en 5 de 9 maestros de vuelo de la Alianza va a un instructor de la **Horda**
   (Villa del Lago → Rocal, Costasur → Entrañas, Astranaar y Punta de Nijel → Cima del Trueno, Trinquete → Durotar).
4. **Forever trae 7 maestros de vuelo y 22 vuelos que Alfa no tiene** (el puerto del este de los Reinos, el monte
   Hyjal…): donde el juego vuela, Alfa camina. Para el caso de Toxic (Ventormenta → Dirge) el plan de hoy es «vuela a
   Villa del Lago y camina 670 s hasta un puerto de Forever» que la red no sabe volar ni sabe de qué nivel es.
5. **La red de viaje nunca aprende un vuelo** en el juego: 0 vuelos aprendidos contra 51 que midió el cronómetro de
   Comodidades; en el WTF quedó `enVuelo = { a = 37, b = 32, t0 = 1796266172 }` sin cerrar. La escena lo reproduce
   idéntico. Y un 3,6 % de los lugares lleva **otra zona** que la del juego («En Bosque del Ocaso» para el Campamento
   Rebelde de Tuercespina; Cima del Trueno como Mulgore; Darnassus como Teldrassil).

---

## Cómo se midió

| Qué | Contra qué (la verdad) | Script / escena |
|---|---|---|
| Marcos de los mapas (`tools/mapas.json`, `/alfa mapas`) | `UiMapAssignment` del cliente (FileDataID 1957219) | `coordenadas/asignaciones_cmp.py` |
| Ida y vuelta mundo→mapa→mundo (`AD.EnMapa` + `Cl.MapaAMundo`) | el mismo punto | `analisis158_coordenadas_conversion.lua` (paso 1) |
| Maestros de vuelo (`Alfa_Viajes/Nodos.lua`, de VMaNGOS) | `TaxiNodes` del cliente | `coordenadas/taxi_cmp.py` |
| Vuelos (`Alfa_Viajes/Vuelos.lua`) | `TaxiPath` del cliente | (en este documento, §C2) |
| Muelles (`Transportes.lua`) | paradas de `TaxiPathNode` (bandera 2) | `coordenadas/muelles_cmp.py` |
| Posadas y portales (`Posadas.lua`, `Portales.lua`) | `AreaTrigger` del cliente | `coordenadas/areatrigger_cmp.py` |
| Comerciantes y PNJ de AlfaDatos | dónde estaba Toxic al abrir su ventana (WTF: `comercio.comerciantesPos`, `aprende.p`) | `coordenadas/juego_vs_datos.py`, escena `…_conversion.lua` (paso 2) |
| Zona de cada lugar (rejilla de `/alfa mapas`) | área del trozo de terreno (MCNK) → `AreaTable` → `UiMapAssignment.AreaID` | `coordenadas/zonas_terreno.py` (+ `.txt`) |
| Centro de cada grupo de puntos (lo que señala la flecha) | el punto real más cercano (VMaNGOS 1.12) | `coordenadas/centros.py` |
| PNJ de servicio con varios lugares | — | `coordenadas/servicios.py` |
| Tiempos de vuelo estimados (`Ruta.lua`: yd/30 + 2 s por escala) | 51 vuelos medidos por Toxic (WTF, `vuelos.tiempos`) | `coordenadas/vuelos_cmp.py` |
| Instructor de clase elegido | su bando (`AD.Info(npc).lado`) | `analisis158_coordenadas_entrenador.lua` |
| Vuelo aprendido por la red | WTF (`alfaViaje.vuelos`, `enVuelo`) | `analisis158_coordenadas_vuelo.lua` |
| Vuelos de Forever | `TaxiNodes`/`TaxiPath` | `analisis158_coordenadas_vuelos_forever.lua` |

Corren con `ALFA_DIST=dist158-coordenadas python -I tools/escena.py <escena>` y
`.venv/Scripts/python -I docs/notas-1.5.8/coordenadas/<script>.py`. No hizo falta armar la 1.4.6: la verdad de cada
número salió del cliente de Forever mismo (sus tablas) o de lo que el juego le dijo a Toxic (su WTF), que pesa más que
comparar con lo que traía Polestar.

---

## Lo que está bien (y libera a las otras áreas de sospechar de aquí)

**1. Mapa ↔ mundo es exacto.** `UiMapAssignment` del cliente: 61 filas, 60 mapas; cada mapa (salvo Azeroth 947) tiene
**una** fila, UiMin (0,0), UiMax (1,1), sin piso ni WMO. `tools/mapas.json` (medido el 29/11 con `/alfa mapas`, juego
1.60.1.71139) coincide **0,00 yd** en los cuatro lados de los 60 mapas. Las ciudades (Ventormenta 1453, Forjaz 1455,
Darnassus 1457, Orgrimmar 1454, Cima del Trueno 1456, Entrañas 1458) también: son rectángulos simples sobre su zona.
Consecuencias:
- `rectaDe` de `DatosPropios.lua:900` (una recta por eje y mapa, medida una vez) es exacta en todo el juego.
- El banco fiel (`fiel.lua`, marcos de `mapas.json`) convierte igual que el juego.
- La ida y vuelta (escena, 196 puntos en 49 zonas) pierde solo el redondeo a 0,1: peor 6,0 yd (Los Baldíos), 4,1 yd
  (Tanaris), ≤ 1 yd en ciudades. Solo 88 de 67 173 lugares caen fuera de toda zona (mapa del continente: ≤ 22 yd).
- Mapas nuevos de Forever en el cliente: 2482 (monte Hyjal, área 616), 2548 (área 16591, al este de las Estepas
  Ardientes), 2652 (área 16651, dentro de Mulgore/Los Baldíos), 2521 y 2665 (Isla Zephras, mismo marco), 2524 (mapa
  2997). Todos medidos.

**2. Tu posición es exacta.** `Cl.MiPosicionMundo` (`Cliente.lua:586`) usa `UnitPosition` afuera de instancias
(norte = 1.er valor, oeste = 2.º, continente = 4.º: correcto) y, si no, el mapa por `GetWorldPosFromMapPos`. El ángulo
de la flecha (`Seguir.lua:76`, `atan2(dOeste, dNorte) − orientación`) también es correcto.

**3. Los lugares de lo clásico están donde Forever los tiene.**

| Comparación | n | Resultado |
|---|---|---|
| Maestros de vuelo (TaxiNodes) | 63 | mediana 0,04 yd; 62 a ≤ 0,1 yd; **Ventormenta (2) a 13,6 yd** |
| Posadas (AreaTrigger) | 42 | 42 a 0,0 yd |
| Portales (AreaTrigger) | 38 de 106 | 38 a 0,0 yd (los otros 68 no viajan al cliente) |
| Muelles (TaxiPathNode, paradas) | 30 | 5–28 yd (la parada es el barco en el agua; el muelle, la orilla) |
| Comerciantes que Toxic abrió en Forever | 16 (17 visitas) | 1,0–5,7 yd (distancia de hablar) |
| PNJ aprendido con lugar (Sargento 733) | 1 | 3,0 yd |
| Piedra de hogar aprendida (Mesón Aguahonda) | 1 | 15 yd del disparador de la posada |

**4. Los centros de grupo caen sobre puntos reales.** De 7102 grupos de PNJ y 2764 de objetos (3+ puntos), ninguno
tiene su centro a más de 40 yd del punto real más cercano (mediana 12,6 / 10,8 yd; p90 23,7 / 22,7 yd).

**5. Los tiempos de vuelo estimados sirven.** Contra los 51 vuelos que Toxic midió: medido/estimado mediana 0,98
(0,85–1,24), error mediano 2 s. Los de varias escalas por Forjaz salen 12–18 % largos (el grifo no aterriza en cada
escala). El barco Menethil→Theramore: estimado 109 s (un tercio del período), medido 141 s (incluye la pantalla de
carga al cambiar de continente); después de medirlo una vez, manda lo medido.

**6. Las guías de oficio y «Buscar cerca» sí filtran el bando** (`Oficios.lua` `Of.Candidatos`/`Of.MasCercano`,
`CercaBuscar.lua` `Cb.Find`, `MotorPasos.lua` `puntosVende`).

---

## Causas raíz (por cuánto pesan en lo que ve Toxic)

### C1. «Entrena tu clase» manda con un instructor de la Horda (o de la Alianza, si eres Horda)

`src/Alfa_Rutas/MotorPasos.lua:1281` (`deEntrenador`): junta a todos los instructores con
`e.clase == clase and e.tipo == 0` **sin mirar `i.lado`** y elige el mejor por camino (`elegir`, línea 1007, que
tampoco lo mira). Hay instructores de las dos facciones para casi todas las clases (guerrero: 16 y 16).

Escena `analisis158_coordenadas_entrenador.lua` (guerrero humano de la Alianza, nivel 35, datos reales; el jugador
parado en cada maestro de vuelo, porque `elegir` mide el camino de los 4 mejores con `V.Estimar` desde el jugador):

| Desde | Instructor elegido |
|---|---|
| Ventormenta (2), Menethil (7) | 914 / 5114, de la Alianza (bien) |
| Theramore (32), Gadgetzan (39) | 8141, Theramore, de la Alianza (bien) |
| Villa del Lago (5) | 985, **Rocal** (Horda), 1481 yd |
| Costasur (14) | 4595, **Entrañas** (Horda), 2648 yd |
| Astranaar (28) | 3043, **Cima del Trueno** (Horda), 4277 yd |
| Punta de Nijel (37) | 3043, **Cima del Trueno** (Horda), 2121 yd |
| Trinquete (80) | 3153, **Durotar** (Horda), 524 yd (al otro lado del agua) |

**5 de 9.** En Kalimdor la Alianza solo tiene instructores de guerrero en Darnassus, Teldrassil y Theramore: lejos de
casi todo, y la Horda gana en recta y en camino. Lo que vería Toxic: la flecha y el rastreador lo mandan a un pueblo
enemigo. (Una primera corrida de la escena sin mover al jugador daba 6 de 9: `V.Estimar(nil, p)` mide desde el
jugador, no desde el punto que se le pasa a `P.Lugar`; en el juego son el mismo.)

Pesa menos de lo que parece en número (las guías de nivel solo ponen 31 pasos `T`, en pueblos con instructores propios
— `tools/guias.py:1138`), pero el paso se evalúa **desde donde estás tú**, no desde donde lo armó la guía: basta con
ir atrasado o adelantado para que caiga en la Horda.

**Por qué el banco no lo vio:** el jugador del banco es de la Horda en Durotar (`api.lua:28`, `fiel.lua`);
`prueba_150_jugador.lua:356` juega cada raza y va adonde diga el paso «entrenar» (`irA`), pero no revisa de qué bando
es el instructor, y como `guias.py` solo pone el paso en pueblos con 3+ instructores propios a menos de 400 yd, en esa
simulación el más cercano casi siempre es el tuyo.

### C2. Forever tiene 7 maestros de vuelo y 22 vuelos que la red de Alfa no conoce

`TaxiNodes` del cliente: 101 nodos; Alfa tiene 63 (todos están en el cliente, ninguno sobra). De los 38 que faltan,
los que tienen bit de personaje (se descubren) y montura son de Forever:

| Nodo | Lugar (mundo) | Bando (montura) | Vuelos del juego (TaxiPath) |
|---|---|---|---|
| 3276 | (0, −9104, −4831) zona 2548 | Alianza | ↔ 5 Villa del Lago, 8 Thelsamar, 71 Vigía de Morgan |
| 3275 | (0, −8180, −5616) puerto del este | Alianza | — |
| 3274 | (0, −8157, −5725) puerto del este | Horda | — |
| 3203 | (0, −7924, −4783) zona 2548 | Horda | ↔ 17, 21, 56, 70 |
| 3205 | (0, −4376, 865) Dun Morogh | Alianza | — |
| 3242 | (1, 4394, −2836) monte Hyjal 2482 | los dos | ↔ 52 Vista Eterna, 53, 559 |
| 559 | (1, 5283, −3307) Nordrassil | los dos | ↔ 3242 |

(3206, 3207 y 3208 son copias de Torio 75, Costasur 14 y Trinquete 80 con otro bit; Toxic conoce los clásicos, así
que el juego le da los números de siempre.) En `TaxiPath` hay 313 pares de vuelo; Alfa tiene 270; **43 del juego no
están** (los 22 de arriba y los de transportes/guion); ninguno de Alfa falta en el juego.

`tools/viajes.py:472` lee `TaxiPath` del juego, pero **salta** todo camino con maestro de salida o llegada
(«ya vienen de VMaNGOS»): justo los vuelos nuevos de Forever.

Escena `analisis158_coordenadas_vuelos_forever.lua`:
- Villa del Lago → 3276 (el juego vuela, camino 11585): Alfa **camina 468 s**. Vista Eterna → Hyjal 3242: **548 s a pie**.
- **El caso de Toxic**, Ventormenta → Dirge Hojágil (Gadgetzan) con sus 16 vuelos: «vuela a Villa del Lago (114 s),
  **camina 670 s** (Senderos: 4555 yd por el suelo) hasta el muelle del barco 11391 de Forever en la zona 2548, barco a
  Tanaris (215 s), camina a Gadgetzan (199 s)». Ese tramo cruza una zona de Forever de la que Alfa no sabe ni el nivel
  (`Alfa_Mundo/Niveles.lua` no la trae; el paquete tiene 2 lugares ahí). Con el 3276 conocido sale **igual**: la red no
  sabe volar ahí. Es exactamente «me manda a dar vueltas que nada que ver»: hacia el este, a un puerto que nunca vio.

`motor/Alfa/Viaje/Aprende.lua:381` aprende un nodo nuevo al abrir un mapa de vuelo donde ya lo conoces, y sus vuelos
con `TaxiGetNodeSlot` a recta × 1,38: se arregla solo **después** de descubrirlo y abrir otro mapa de vuelo; antes,
ninguna ruta lo usa ni lo propone.

**Por qué el banco no lo vio:** el banco usa los mismos datos que el paquete (VMaNGOS/CMaNGOS); no hay nada contra qué
compararlos. La verdad está en el cliente (`TaxiNodes`, `TaxiPath`, `TaxiPathNode`) y ya se sabe leer.

### C3. La red de viaje no aprende ningún vuelo en el juego

WTF de Toxic (02/12 20:57): `AlfaDB.alfaViaje.vuelos = {}` (y en el `.bak` del 01/12 también) mientras
`AlfaNucleoCharDB.vuelos.tiempos` (el cronómetro, `Alfa_Comodidades/VueloReloj.lua`) tiene 51 vuelos; el de hoy,
`37>32 = 307 s`. Y `AlfaCharDB.alfaViaje.enVuelo = { a = 37, b = 32, pedido = 1796266171, t0 = 1796266172 }` quedó sin
cerrar (ya había aterrizado: `sigue.desde = 1796266480`).

`motor/Alfa/Viaje/Aprende.lua:527` (`alAterrizar`) corre **una vez**, en `PLAYER_CONTROL_GAINED`, y se va si
`Cl.EnVuelo()` (`UnitOnTaxi`) aún dice que vas en el grifo; nadie lo vuelve a mirar. El cronómetro, en cambio, mira 5
veces por segundo y sí lo mide. Escena `analisis158_coordenadas_vuelo.lua`:

```
banco (UnitOnTaxi ya es false en el evento):  vuelos aprendidos: 307 · enVuelo sin cerrar: no
juego (UnitOnTaxi aún es true en el evento): vuelos aprendidos: ninguno · enVuelo sin cerrar: { a = 37, b = 32, t0 = 1796266172 }
```

La segunda línea es el WTF de Toxic número por número. Pesa poco en la ruta (lo estimado está a ±2 s), pero: dos
cuentas de tiempo de vuelo que no se hablan (CLAUDE.md, 1.5.5: «una sola cuenta de tiempo»), la red nunca mejora sus
vuelos con escalas (12–18 % largos) y todo lo que la manada comparte de vuelos sale vacío.

**Por qué el banco no lo vio:** en el banco `UnitOnTaxi` cambia en el mismo instante que la escena dispara el evento.
Hipótesis a confirmar con la sonda S1.

### C4. Un 3,6 % de los lugares lleva otra zona que la del juego

`tools/datos.py:1624` (`a_mapa`) pone la zona de cada lugar con la rejilla de `/alfa mapas` (400 × 400 celdas por
continente: 61–92 yd por celda en Kalimdor, `C_Map.GetMapInfoAtPosition` del mapa del continente). Contra el área del
terreno del juego (muestra de 1500 lugares de PNJ de servicio, `zonas_terreno.txt`): igual 1298, ciudad bien 153,
**distinta 49 (3,6 %)**. Casos: el Campamento Rebelde de Tuercespina (Cabo Bluth, Sargento) sale «Bosque del Ocaso»;
la estación de Algaz sale Dun Morogh (es Loch Modan); Cima del Trueno sale Mulgore (230 lugares dentro de su marco);
Darnassus sale Teldrassil (42); Entrañas, Tirisfal (49) o Bosque de Argénteos (39) (cuentas dentro del marco de la ciudad: una parte sí es de la zona de abajo, como las ruinas sobre Entrañas).

No mueve la flecha (va en yardas del mundo) ni los pines (`Pines.lua` proyecta del mundo), pero sí lo que se **lee**:
el rastreador escribe «En Bosque del Ocaso» (`Rastreador.lua:360`) cuando estás en Tuercespina, «Misiones de la zona»
agrupa mal, y las guías nombran otra zona. En el WTF: Toxic abrió a Cabo Bluth (734) y el juego dijo mapa 1434
(Tuercespina); el paquete dice 1431. Toxic lo leería como «me manda a otra zona».

**Por qué el banco no lo vio:** el banco fiel decide la zona del jugador **con la misma rejilla** que el paquete
(`fiel.lua`, `GetMapPosFromWorldPos` sin mapa): nunca puede no estar de acuerdo (escena `…_conversion.lua`, paso 2:
«el banco fiel diría 1431»).

### C5. Lo de Forever no tiene destino hasta que alguien lo pisa

El paquete no trae PNJ ≥ 200000 ni misiones de Forever (79 363, 88 756, 95 214, 96 394, 98 283 en el WTF de Toxic), y
casi nada en las zonas nuevas (2482: 5 lugares; 2548: 2; 2652: 77). El cliente solo trae zonas de misión
(`QuestPOIBlob`) de **22** misiones, todas de Forever (91 564–96 921). Para el resto, el destino sale del juego en vivo
(`Ligero.lua` `Lg.DelJuego`: `C_QuestLog.GetNextWaypoint`/`GetQuestsOnMap`) o de lo aprendido (`Aprende.lua`, `zo`). Es
correcto que así sea; lo que falta es **saber cuándo** el dato del juego y el del paquete no coinciden (sonda S3).

### Menores (anotados, no explican la queja)

- **Ventormenta (nodo 2)**: el maestro de vuelo de Forever está a 13,6 yd de VMaNGOS.
- **Darkmoon** y otras fiestas: el PNJ de la feria trae los dos lugares (Elwynn y Mulgore) y la marca de fiesta es por
  PNJ, no por lugar: no se sabe cuál de los dos está puesto. De 3121 PNJ de servicio, 58 tienen más de un lugar; casi
  todos son fiestas o patrullas.
- **La zona se hereda a los lugares de una mazmorra** (`DatosPropios.lua:844`): un PNJ con un lugar afuera y otro
  dentro le pone al de adentro la zona de afuera; `rectaDe` gasta tres preguntas y cae al respaldo. Sin error de lugar.
- **Isla Zephras**: 2521 y 2665 tienen el mismo marco; `datos.py` pone todo en 2521. Si el juego dice 2665 al jugador,
  el rastreador escribiría «En …» de más.
- **El banco por defecto no pasa nada al mapa**: `api.lua:593` (`GetWorldPosFromMapPos` = nil) y sin
  `GetMapPosFromWorldPos`; solo 22 de 325 `prueba_*.lua` usan `BANCO_FIEL=1`. En las otras 303, `AD.Lugares` devuelve
  `{}` y los destinos salen de comodines: el banco casi nunca prueba un destino de verdad.

---

## Propuesta

### P1. Instructor de tu bando (C1) — `src/Alfa_Rutas/MotorPasos.lua`
En `deEntrenador`, saltar `i.lado` distinto del tuyo (como `puntosVende`, línea ~1094, con `miLado()`); con todos del
otro bando o ninguno en tu continente, el de tu bando más cercano en cualquier continente (la flecha planea el viaje).
**Prueba** `prueba_158_coordenadas_entrenador.lua` (de la escena): los 9 lugares de la Alianza dan instructor de la
Alianza, y los equivalentes de la Horda dan de la Horda. Falla con HEAD (`tools/falla_antes.py`).

### P2. La red de vuelo, del cliente (C2) — `tools/viajes.py`, `src/Alfa_Viajes/Nodos.lua`, `Vuelos.lua`
- Leer `TaxiNodes` (lugar, continente, bit de personaje, monturas → bando: `MountCreatureID[1]` Horda / `[2]` Alianza;
  `Flags & 1/2`) y agregar los nodos con bit > 0 que VMaNGOS no trae (3203, 3205, 3242, 559, 3274, 3275, 3276); poner el
  nodo 2 en su lugar del cliente.
- Leer los caminos de `TaxiPath` entre maestros (de/a > 0) con sus yardas de `TaxiPathNode` (como `tramo()` ya lo
  hace para los barcos) y agregar los que faltan (los 22).
- Guardián en `tools/prueba.py` (`viajes.py --revisar`, sin escribir): falla si el cliente tiene un nodo con bit > 0 o
  un vuelo entre nodos con bit > 0 que el paquete no trae, o si un nodo está a más de 20 yd del cliente.
- **Prueba**: `prueba_158_vuelos_forever.lua` (de la escena): Villa del Lago → 3276 con el nodo conocido da un tramo
  «vuelo»; Ventormenta → Dirge con 3276 conocido ya no camina 670 s.
- Para navegación (no es de aquí): el nivel/peligro de la zona 2548 en la ruta (hoy Alfa no lo sabe).

### P3. Aprender el vuelo al aterrizar de verdad (C3) — `motor/Alfa/Viaje/Aprende.lua`
- `alAterrizar`: si `Cl.EnVuelo()` sigue true, volver a mirar con `B.Despues(0.5)` hasta 10 s (o, mejor, colgarse de
  `FLIGHT_ENDED` de `VueloReloj`, que ya sabe cuándo bajaste).
- Una sola cuenta: `VueloReloj` anota con `V.Anotar("vuelo", …)` y lee `V.TiempoVuelo`; una migración pasa los 51
  `vuelos.tiempos` de cada personaje a `AlfaDB.alfaViaje.vuelos` (los de una escala; los de varias, como «medido de
  punta a punta», C53 de `Seguir.lua`).
- Al entrar, un `enVuelo` con `t0` de hace más de `VUELO_MAX` se borra.
- **Prueba**: `prueba_158_vuelo_aterriza.lua` (de la escena) con `UnitOnTaxi` aún true en `PLAYER_CONTROL_GAINED` →
  el vuelo queda aprendido y `enVuelo` cerrado.

### P4. La zona de cada lugar, del terreno (C4) — `tools/datos.py`
- `a_mapa`: la zona = área del trozo de terreno (MCNK, ya lo lee `viajes.py` `Areas`) subiendo `AreaTable` hasta su
  raíz → mapa por `UiMapAssignment.AreaID`; las ciudades (WMO: el terreno dice la zona de abajo) por su marco **y** la
  rejilla, como hoy. Precisión de 33 yd en vez de 60–92.
- `tools/mapas.json` contra `UiMapAssignment` en `prueba.py` (los marcos pueden salir del cliente sin `/alfa mapas`;
  la rejilla sigue sirviendo de respaldo): una actualización de Forever que mueva un mapa se ve sin entrar al juego.
- `DatosPropios.lua:844`: no heredar la zona a un lugar de otro continente/instancia.
- **Prueba**: `prueba_158_zonas.lua`: Cabo Bluth (734) en 1434, la estación de Algaz en 1432, un instructor de Cima del
  Trueno en 1456; y `zonas_terreno.py` como revisión en `datos.py` (≤ 0,5 % distintas fuera de ciudades).

### P5. Qué medir en el juego (sondas de solo lectura en `/alfa confirmar`)
El banco no puede saber lo que el servidor de Forever hace; esto lo dice en una sesión normal, sin pedir nada:

- **S1 «Aterrizar»**: en `PLAYER_CONTROL_GAINED` anotar `UnitOnTaxi("player")` en ese instante, a 0,5 s y a 2 s.
  Confirma C3.
- **S2 «Mapa de vuelo»**: al abrir un maestro de vuelo, `GetTaxiMapID()` y, de cada nodo de `GetAllTaxiNodes`, su lugar
  en el mundo contra `Nodos.lua` (yd) y los ids que la red no tiene. Confirma C2 y que `GetTaxiMapID` es el mapa del
  continente (si no, `Aprende.lua:381` no podría pasar el nodo al mundo).
- **S3 «Destinos»**: en cada `GOSSIP_SHOW`, `MERCHANT_SHOW`, `TRAINER_SHOW`, `QUEST_DETAIL/COMPLETE`, `TAXIMAP_OPENED`:
  id del PNJ, `UnitPosition`, `GetBestMapForUnit` contra `AD.Mundo(npc)` y su zona del paquete. Cuenta: cuántos, mediana
  de yardas, los de más de 30 yd y las zonas distintas (hoy `Aprende.lua` C7 solo guarda los lejanos y no cuenta los
  buenos). Y por cada misión del registro con punto del juego (`GetNextWaypoint`/`GetQuestsOnMap`), la distancia al
  lugar que usa Alfa (`GuiaP.Lugar`): dice si Forever movió objetivos o entregas de lo clásico.
- **S4 «Instructor de oficio»** (para oficios): en `TRAINER_SHOW` de un instructor de oficio, qué rangos ofrece. Dice
  si en Forever Stephen Lomocenteno (5482, Ventormenta) enseña Cocina Artesano o si de verdad hay que ir con Dirge.

---

## Para repartir

| Hallazgo | Área |
|---|---|
| P1 instructor del otro bando (`MotorPasos.lua:1281`) | rutas / guías |
| P2 nodos y vuelos de Forever en `viajes.py`; la zona 2548 (nivel, peligro) en la ruta del caso de Toxic | navegación / viajes |
| El caso Ventormenta → Dirge sale por el puerto del este (670 s a pie por una zona de Forever) | caso / navegación |
| P3 aprender vuelos al aterrizar + una sola cuenta con `VueloReloj` | navegación (Viaje) / comodidades |
| P4 zona por terreno en `datos.py` y guardián de `mapas.json` | datos |
| S4 ¿quién enseña Cocina Artesano en Forever? | oficios |
| El banco por defecto sin `GetMapPosFromWorldPos` (303 de 325 pruebas sin destinos de verdad) | banco / calidad |
| Fiestas por lugar (Darkmoon: ¿cuál de los dos sitios?) | datos |
