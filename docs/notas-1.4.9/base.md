# 1.4.9 — navegación propia: la base (coordinador)

Lo que hizo el coordinador antes de los paquetes A-E, y lo que cada paquete tiene que saber.
Plan: `docs/PLAN-1.4.7-1.5.0.md` («1.4.9»). Bases anteriores: `docs/notas-1.4.7/base.md`, `docs/notas-1.4.8/base.md`.

## Qué hay

- **`tools/viajes.py` → `src/Alfa_Viajes/`** (LoadOnDemand, `Dependencies: Alfa`): la red de viaje propia, armada desde
  VMaNGOS (GPL-2.0+) y CMaNGOS Classic-DB (GPL-3.0), con sus licencias al lado (`LICENSE-*`, `COPYRIGHT-CMaNGOS.md`,
  `LEEME.md`). Solo números; ningún texto de Blizzard (los nombres los da el juego). **~310 KB** (Caminos.lua 242 KB, el
  resto 12 KB). Huellas en `tools/huellas.json`, avisos en `tools/legal.py` (AVISOS y TERCEROS), `CREDITOS.md`
  al día, y `tools/empaquetar.py` exige sus archivos.
- **`motor/Alfa/Viaje/`** (archivos nuevos, `null` en `motor/BASE.json`): `Viaje.xml` carga `Viaje.lua` (API y
  puente del destino), `Textos.lua`, `Datos.lua` (paquete, red, nodos, red a pie), `Ruta.lua` (Dijkstra), `Aprende.lua`
  (lo que se aprende al jugar) y `Comando.lua` (`/alfa viaje`). Global **`AlfaViaje`** = `AlfaBase.Viaje` = **`N.Viaje`**
  (`B.Publicar("Viaje")`). `tools/build.py` pone `Viaje\Viaje.xml` en `Alfa.toc` justo después de `Base\Base.xml`
  (antes del motor). No usa nada de `ns`.
- **`motor/Alfa/Base/Puente.lua`**: `B.NavDelMotor()` = el `Nav` del motor, por nombre (como `GuideWindowOn`); se va con él.
- **`tools/migrar.py`**: tabla `VIAJE` (`Nav.X → N.Viaje.Y`), `"Nav"` en `TABLAS`, `FormatDistance → Viaje.Distancia`
  en `MAPA`; en `motor/` (`--motor`) `ns.Nav.X → B.Viaje.Y`. De paso, arreglada una `\b` que era un carácter de
  retroceso en la búsqueda de la primera posición (`m0`), que nunca encontraba nada.
- Textos nuevos: inglés en `motor/Alfa/Viaje/Textos.lua` (va en `AlfaViaje.EN`; `tools/textos.py` lo lee como `M.EN`),
  7 traducciones en `textos/<loc>/Alfa_1.4.9-base.json`. Falta `tools/textos.py generar` (lo hace quien junta).

## La API (`N.Viaje`, en `motor/` `B.Viaje` o `AlfaViaje`)

Coordenadas: de un mapa en 0-100 (como todo Alfa); del mundo en yardas `{ c, wx, wy }` (como `Cl.MapaAMundo`).
Un punto puede ser `{ c, wx, wy }` o `{ map, x, y, f }`; `nil` = el jugador.

### El destino de la flecha (puente: le pasa la llamada al motor mientras la flecha sea suya)

| N.Viaje | Da | Era (Nav.) |
|---|---|---|
| `Destino(mapa, x, y, etiqueta, op, parada, z, aviso)` | el destino o false. `op` = el marco (`"e"`) como antes, o `{ marco, parada, z, aviso, retener }` (`retener` = `KeepTarget`) | `SetTarget` |
| `DestinoActual()`, `DestinoPropio()` | el destino / bool (puesto a mano) | `GetTarget`, `IsOverride` |
| `Soltar()`, `Borrar()` | — | `ReleaseTarget`, `ClearTarget` |
| `Retener(d)`, `Retenido()` | bool | `KeepTarget`, `IsHeld` |
| `Sostener(mapa, x, y, etiqueta, marco)`, `DejarDeSostener()` | el punto / — | `Hold`, `Unhold` |
| `Mover(d, mapa, x, y)` | bool | `MoveTarget` |
| `ZonaDestino()`, `MundoDestino()` | nombre; c, wx, wy, z | `GetTargetZoneName`, `GetTargetWorld` |
| `Desfase()`, `DistanciaDestino()` | norte, oeste (yd); yd | `TargetOffset`, `GetDistance` |
| `OtroPunto(i)` | bool | `NextSpot` |
| `Empezar(d, nombre, etiqueta, termina)`, `ViajeActual()`, `Terminar(llegaste)`, `VolverALaGuia()` | viaje / bool | `StartTrip`, `Trip`, `EndTrip`, `BackToGuide` |
| `Tramos()` | los tramos que sigue la flecha, el actual | `GetRoute` |
| `RADIO` | 8 (yd) | `DEFAULT_RADIUS` |

Sin motor (`B.NavDelMotor()` nil: 1.5.0, o el banco), N.Viaje guarda su propio destino con los mismos campos
(`map, x, y, f, label, kind = "manual", stop, z, warning, r, persistent`), avisa `WAYPOINT_CHANGED` y `NAV_TRIP`, y
`Tramos()` da su propia ruta.

### Rutas (propias)

| N.Viaje | Da |
|---|---|
| `Ruta([desde, hasta, op])` | tramos o nil, motivo. Sin nada: de ti al destino de la flecha (con tu velocidad real) |
| `Estimar(desde, hasta, op, sinPiedra)` | segundos o nil, motivo. `op` también puede ser el `budgeted` de antes (true) y `sinPiedra` su `noHearth`: `Nav.EstimateTravel(a, b, true, true)` se cambia por nombre |
| `Nodo(id)` | `{ id, c, wx, wy, faccion (= faction: 1 A, 2 H, 3 los dos), clase, nombre (= name, del juego), map, x, y }` |
| `NodosConocidos()` | `{ [id] = true }` (una copia) |
| `NodosPorAprender(c, out)` | `out` con los nodos del continente c que puedes aprender (tu facción, sin los de clase) |
| `Posada()` | `{ c, wx, wy, nombre }` de tu piedra de hogar, o nil |
| `Camino(c, x1, y1, x2, y2)` | `{ x, y, x, y, ... }`, yardas (por la red a pie; a menos de 120 yd, derecho) o nil, motivo |
| `Distancia(yd, op)` | el texto de `ns.FormatDistance` (yardas o metros según `nav.distanceUnit`; `op.round`, `op.compact`) |
| `Cargar()`, `Listo()`, `Motivo()` | el paquete (nunca en combate; motivos de LoadAddOn, `COMBATE`, `ESQUEMA`, `INCOMPLETO`) |
| `Aprendido()`, `Anotar(tipo, datos, deOtro)` | lo aprendido para compartir; anotar `"vuelo" { a, b, segundos }` o `"barco" { id, lado, salida, viaje }` (lo de otro solo llena lo que no sabes) |
| `Medidas()` | ms de lo último: `ruta`, `estimar`, `cargar`, `red`, `caminos` |

`op` de Ruta/Estimar: `{ velocidad, piedra = false, soloAPie, presupuesto, faccion, conocidos, real }`.
Motivos: `sinDatos` (no está el paquete), `combate`, `ocupado` (tope de ms del cuadro), `punto` (no se sabe dónde),
`sinRuta`, `sinDestino`.

Tramo: `{ tipo = "pie"|"vuelo"|"barco"|"zepelin"|"tranvia"|"portal"|"piedra"|"hechizo"|"aprendido", kind (el del
motor: walk, fly, boat, zeppelin, tram, portal, hearth, teleport), desde, hasta (= from, to), segundos (= seconds),
resto (= rest), yardas (a pie), nodos (vuelo: cada escala), transporte, lado, espera, portal, hechizo, objeto, final }`.

### Cómo decide (Ruta.lua)

Dijkstra sobre ~70 puntos armados para cada pregunta: inicio, final, maestros de vuelo de tu facción (y de tu clase),
muelles, portales que sirven aquí (entrar al lugar del final, salir del lugar del inicio, de afuera a afuera como
Darnassus), tu posada y tus hechizos de viaje.
- a pie: línea recta x1,25 a 7 yd/s (Ruta() desde ti: la velocidad del juego, `N.LeerNumero(GetUnitSpeed)`, 4-14);
- vuelo: yardas del vuelo / 30 + 2 s por escala, o lo medido; se vuela desde uno que no conoces (de tu continente o el
  del final: se aprende ahí), nunca hacia él;
- barco, zepelín, tranvía: espera (lo que falta para la próxima salida vista, si no medio período) + viaje (lo medido,
  si no un tercio del período; el tranvía, el de su carro + 10 s);
- portal: 5 s; piedra de hogar: 15 s, solo si está lista, sin misión con tiempo, si sin ella pasa de 3 min y ahorra 2;
  hechizo de clase: 10 s si ahorra 1 min y un quinto (con su runa y sin recarga).
Guarda cada respuesta 5 s (64 a la vez) por celda de 25 yd; en combate solo contesta lo guardado; `op.presupuesto`
topa a 8 ms por cuadro. Nada se arma por cuadro: la red una vez al cargar el paquete (~600 líneas) y la red a pie
la primera vez que alguien pide un camino, en pedazos de 2 ms por cuadro.

### Lo que aprende (Aprende.lua)

`AlfaDB.alfaViaje` (cuenta: `vuelos["a:b"] = { s, n }`, `barcos[id][lado] = { salida, viaje }`, `nodos` y `enlaces` de
Forever, `saltos`) y `AlfaCharDB.alfaViaje` (personaje: `conocidos`, `piedra`, `enVuelo`, `delMotor`).
- Mapa de vuelo (`TAXIMAP_OPENED`): conocidos (actual y alcanzable), un nodo que la red no trae (de Forever: lugar,
  nombre y facción) y las escalas de cada ruta (`TaxiGetNodeSlot`: vuelos nuevos, recta x1,38). Mapa del mundo
  (`C_TaxiMap.GetTaxiNodesForMap`) una vez por sesión, y los nombres de cada nodo.
- Vuelos medidos: `TakeTaxiNode` (gancho seguro) + `PLAYER_CONTROL_LOST/GAINED`; solo si aterrizas a 150 yd del
  destino; el vuelo en curso está guardado (sobrevive a un /reload en el aire).
- Barcos: muestras de posición cada 10 s (cada 2 s cerca de un muelle o llegando de un salto; nada en combate ni en
  instancias); parado en un muelle y luego parado en el otro = salida y viaje.
- Saltos de Forever: una pantalla de carga que te deja a más de 1000 yd (u otro continente) va de donde estuviste
  parado antes a donde te paras después; si nada conocido lo explica (muelle, portal, hechizo, piedra), se anota y,
  visto dos veces, entra como transporte `aprendido` de ida.
- Piedra: al usarla (`UNIT_SPELLCAST_SUCCEEDED` 8690) o, al cambiar de posada, la posada a 200 yd de ti.
- Una sola vez: los conocidos y la posada del motor pasan a lo propio (`P.HeredarDelMotor`, se va en la 1.5.0).

## Para los paquetes (A-E)

1. `python -I tools/migrar.py --ver <tus carpetas>` y luego sin `--ver`. Cambia `A.Nav.SetTarget(` → `N.Viaje.Destino(`
   y los alias `local Nav = A.Nav` (si TODO lo que usa tiene nombre; si no, dice qué falta: `nearby`, `travel`,
   `arrow`, `alerts`, `danger`, `GetTravelData`, `OtroLugar`...). En `motor/`: `--motor`.
2. Lo que **no** tiene pareja todavía (a mano o en su paquete): `Nav.GetTravelData()` (Grifo, Barcos, Trayecto,
   Vuelo: la red propia se lee con `V.Nodo`, `V.NodosConocidos`, `V.Ruta`; si hace falta la lista entera, pedirla
   aquí), `Nav.travel.*` (TaxiName, PlaceName, Remaining...), `Nav.nearby`, `Nav.arrow`, `Nav.alerts`, `Nav.danger`,
   `Nav.OtroLugar` (lo escribe Rutas), `Nav.Ir`, `Nav.SayHandedOff/SayGuideHidden`, `Nav.ResetArrowPosition` (E),
   `Pins.*` (→ `N.Pines`, 1.4.9 B/E), `PlayerPoint`, `RouteStrokes/RouteLines` (Mundo), `DirectTravelCost`.
3. Lo que cambia de forma: `Estimar` es propio (±25 % del motor en 24 viajes; ver abajo); sus caminatas son rectas
   x1,25 (no la medida del motor). `Nodo` no trae `short`; `name` sale del juego (vacío hasta que el mapa del mundo lo
   diga). `NodosConocidos` es una copia. Los druidas de Claroscuro: sin sus dos vuelos de clase (no están en las bases).
4. Lo que solo tiene Forever (el barco del puerto de Ventormenta, Powderfuse, el continente 2991, vuelos nuevos) no
   está en las bases: se aprende al jugar (y la manada lo podrá compartir con `V.Aprendido/V.Anotar`, Red por definir).
5. En el banco: `AlfaViaje._p` (P) es lo de adentro: `P.Red()`, `P.Personaje()`, `P.Cuenta()`, `P.Olvidar()` (borra lo
   guardado), `P.version` (súbelo al cambiar conocidos a mano), `P.Muestra/AlSalirDelMundo/AlEntrarAlMundo/AlTomar/
   AlPerderControl/AlAterrizar` (lo aprendido), `P.sincrono = true` (la red a pie de una vez). El banco da
   `Enum.FlightPathState` en 0: una prueba que lo use pone los del juego (0, 1, 2). Para simular un /reload del
   paquete: `P.OlvidarCarga()` y `LOADED["Alfa_Viajes"] = nil`.

## Formato del paquete (esquema 1; `V.ESQUEMA`, `tools/viajes.py` `ESQUEMA`)

Cada archivo: `V.Agregar(tipo, [[ ... ]])`, una línea por registro `id<TAB>campos;...`, yardas del mundo con una décima.

| Tipo | Campos |
|---|---|
| `nodos` | `id	c;wx;wy;faccion[;D]` (facción 1 A, 2 H, 3 las dos; `D` = solo druidas) — 63 |
| `vuelos` | `a	b,yardas,b,yardas,...` (vuelos directos; yardas = `extra_cost` x 3600 de CMaNGOS, revisado contra el motor: los 266 iguales) — 270 |
| `transportes` | `id	tipo;periodo ms;faccion;c,x,y;c,x,y[;viaje s]` (1 barco, 2 zepelín, 3 tranvía) — 9 |
| `portales` | `id	c,x,y;c,x,y;nivel` (areatrigger de ida) — 111 |
| `posadas` | `id	c,x,y` (areatrigger de posada) — 42 |
| `hechizos` | `id	c,x,y;reactivo` (a dónde lleva cada hechizo de viaje de clase) — 7 |
| `puntos` / `lados` / `vueltas` | red a pie: `id	c,x,y` (1191); `id	otro,yardas,...` (2046 tramos); `a>b	x,y,...` (los puntos del medio, Douglas-Peucker ±6 yd: 16 975 de 174 107) |

## Medidas

- Banco (`BANCO_PERFIL=1`, `prueba_149_viaje.lua`): una ruta sin nada guardado **0,23 ms** de promedio, **0,78 ms** la
  peor (150 rutas); guardada 0,027 ms; la red a pie 25 ms en total (en el juego, en pedazos de 2 ms por cuadro) y un
  camino largo 0,12 ms. Ver `tools/perfil.py` en el informe.
- 24 de 24 viajes comparables dentro de ±25 % del motor; 6 con «rareza del motor» (su medida a pie en el banco camina
  ~1000 yd desde el maestro de vuelo de Villa Oscura, Lakeshire, Pico Nidal, Pico del Espolón y Auberdine): ahí Alfa es
  más rápido y sus tramos tienen sentido.
- POLESTAR: 5286 → 5286 (nada sube; baja cuando los paquetes migren).
- Fábrica sin cambios (926 rutas; Viaje no agrega ajustes).

## Pruebas

- `tools/banco/prueba_149_viaje.lua`: red, el barco de Forever aprendido, 30 viajes contra el motor, el puente, lo
  aprendido (mapa de vuelo, vuelo medido, salida de barco), distancias, ms.
- `tools/banco/prueba_149_viaje_borde.lua`: maestro sin conocer, otra facción, combate, velocidad en secreto, sin ruta,
  mapa de Forever aprendido, /reload a medio vuelo y a medio viaje, mazmorra, piedra y mago, sin motor, ráfaga.
- Las dos fallan con HEAD (`tools/falla_antes.py`).

## Pendiente (para los paquetes o la 1.5.0)

- La flecha (`motor/Alfa/Nav/Arrow.lua`, E) sigue en los tramos del motor; cuando use `N.Viaje.Ruta()`, el destino
  propio (sin motor) pasa a mandar y `Tramos()` deja de pedírselos al motor.
- Lados entre zonas: las caminatas son rectas x1,25; `Camino()` ya da el camino por la red a pie para quien quiera
  dibujarlo o medirlo (la ruta no lo usa todavía para no pagar su costo en cada pregunta).
- Elevadores (Entrañas, Cima del Trueno, el Gran Elevador): no son tramos propios (van dentro de la caminata).
- Compartir lo aprendido por la Red de la manada (C): `V.Aprendido()` / `V.Anotar(..., deOtro)` ya están.
