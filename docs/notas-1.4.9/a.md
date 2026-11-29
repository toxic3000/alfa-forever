# 1.4.9 — paquete A (Rutas)

## Navegación de Rutas a `N.Viaje`
- `python -I tools/migrar.py Alfa_Rutas`: 95 cambios automáticos en 15 archivos (`Nav.SetTarget/GetTarget/StartTrip/EndTrip/Trip/ReleaseTarget/MoveTarget/IsOverride/GetRoute/BoundInn/EstimateTravel/GetTaxiNode` → `N.Viaje.Destino/DestinoActual/Empezar/Terminar/ViajeActual/Soltar/Mover/DestinoPropio/Tramos/Posada/Estimar/Nodo`, `FormatDistance` → `N.Viaje.Distancia`).
- A mano:
  - **Tu lugar:** `M.Aqui()` (Base.lua, de `N.Cliente.PosicionEnMapa`) en vez de `A.PlayerPoint` en 16 archivos.
  - **La línea recta:** `M.LineaRecta(a, b)` y `M.LEJOS` (Base.lua; misma cuenta que `DirectTravelCost`: yardas / 7, otro continente 3600) en Cerrar, Grifo, Indice y Viaje.
  - **Grifo.lua:** sin la ruta del motor, los vuelos que conoces de `N.Viaje.NodosConocidos` + `N.Viaje.Nodo` (era `GetKnownTaxiNodes` + `GetTravelData().taxi`); el nombre del maestro, el del juego (`Nodo().nombre`), sin `travel.TaxiName`; las escalas de los tramos propios (`nodos`, ids) también valen.
  - **Peligro.lua:** la zona de cada punto del camino la da el juego (`Pg.ZonaEn`: el punto sobre el mapa del continente, `C_Map.GetMapInfoAtPosition`); era `Nav.danger.ZoneAt`/`travel.ZoneOf`. Los tramos, de `N.Viaje.Tramos`; la clave del camino lleva la firma de la ruta (antes `travel.version`) y «Entendido» queda por destino (no vuelve al rehacerse la ruta).
  - **Vuelo.lua:** el lugar de cada ranura del mapa de vuelos: `N.Viaje.Nodo` y, si no lo trae (los de Forever), la posición que da `C_TaxiMap.GetAllTaxiNodes` (era `Maps.TaxiNodeByName`). `objetivo` → `destinoDelPaso` (el contador lo tomaba por un accesor del motor en otros archivos).
  - **Viaje.lua («Llévame a…»):** destino, viaje y tramos por `N.Viaje`; `Vj.TextoTramo(leg)`: los tramos propios no traen texto («Vuela a Ventormenta», «Toma el barco», «Usa tu piedra de hogar»...).
  - **Hogar.lua:** la piedra en la ruta por `N.Viaje.Tramos` (era `travel.CurrentLeg`).
  - **Rastreador, Flecha, Cerca, Ciudades, Planes:** destino, desfase, zona y viaje por `N.Viaje`; el nombre de cada oficio por `M.Oficios.Nombre` (cliente) en vez de `nearby.ProfessionName`. `Ciudad.lua`: `cerca()` → `buscarCerca()` (otro falso accesor del contador).
- **Sin pareja todavía (se quedan, anotado):**
  - `Nav.nearby` (Find, Go, KINDS, Fits) en Cerca.lua: el buscador de servicios cercanos del motor. Hace falta un `N.Viaje.Cerca(tipo)` propio (de `AD.Info` banderas: vende, repara, posada, banco, subasta, establos, entrena, vuelos) — lo propongo para quien arme la flecha (E) o la 1.5.0.
  - `Nav.GetTravelData` (Viaje.lua «Llévame a…», Barcos.lua): la lista entera de lugares (maestros, posadas, muelles, portales con nombre). Pido al coordinador `N.Viaje.Lugares()` (o una lista de transportes y posadas con su lugar) para terminarlo.
  - `Nav.travel.Transit` / `NextArrival` y `PlaceName` (Barcos.lua): los horarios y los nombres de los muelles.
  - `Nav.travel.Replan` / `WalkCostHook` (Montura.lua): el camino a pie o en montura entra al planificador del motor; con la ruta propia sería `op.velocidad` de `N.Viaje.Ruta`.
  - `Nav.arrow` (modo de llegada, Rastreador) y `ResetArrowPosition` (Flecha): son de la flecha (paquete E).
  - `A.Pins` (Barcos, CerrarTodo, Entrega, MapaGrupo, RutaGrupo): esperan `N.Pines`.
  - `Maps.GetZoneLevels` (Peligro.lua): los niveles de zona propios no existen todavía (B/coordinador).
  - Ningún uso de `Dungeons.GuideTo/HandinPlan` en Rutas (solo `Dungeons.List/Get/Quests/Entrance/PlanStops`, que son datos).
- `sin_polestar` (Alfa_Rutas, con el código de `tools/sin_polestar.py`): **1094 → 819**. Navegación **324 → 54**; Mapas **6 → 3**; Núcleo 30 → 28; Motor de guías 324 → 324; Datos 304, Interfaz 75, Comodidades 18, Equipo 13 sin cambio. Nada sube. No corrí `--aceptar`.

### Las pruebas que miraban el motor (puente 1.4.9)
En `prueba_128/129/130/132/133/142/143_rutas`, `137_mundo`, `138_mundo` y `galeria142`, `con(...)` lleva `puente149`: lo que la prueba pone en `A.PlayerPoint` lo ve `N.Cliente.PosicionEnMapa`; `A.DirectTravelCost` → `Rutas.LineaRecta`; `Nav.GetTaxiNode` → `N.Viaje.Nodo`; `Nav.BoundInn` → `N.Viaje.Posada`; y en `138_mundo` `GetKnownTaxiNodes`/`GetTravelData().taxi` → `N.Viaje.NodosConocidos`/`Nodo`. `138_mundo` (peligro del camino) simula `C_Map.GetMapInfoAtPosition` en vez de `Nav.danger.ZoneAt`. `133_rutas` simula `Nav.GetRoute` además de `travel.CurrentLeg`. `142_objetos`: al terminar el objetivo la cuenta llega a 6/6, como en el juego (ver O29).

## Mejoras hechas
- **R20** — «Misiones para ti» en Buscar cerca (`CercaMisiones.lua`, página `misiones` del menú, `/alfa cerca misiones`): las que puedes tomar ya (`AD.Elegible`: nivel, raza, clase, previas, «una de», excluyentes, las que piden otra en tu registro; sin grises ni las que llevas), de quien las da más cerca (a menos de 2500 yd, tu continente), hasta 8, con nivel, quién, zona y tiempo a pie; clic → la flecha (`N.Viaje.Destino` + `Empezar`). Lo pesado (el índice al revés `AD.PrepararIndices` y un mapa propio de dadores por continente, 150 por cuadro) se arma la primera vez que abres la página, nunca en combate; la lista vale 30 s o hasta que te mueves 60 yd. La portada solo enseña lo ya sabido («3 cerca de ti»).
- **R21** — «¿De dónde sale?» en el clic derecho de una meta de juntar (`DeDonde.lua`): las dos opciones de Recolección (`AlfaRecoleccion.Opciones`: cerca y recomendado), los tres que más lo sueltan con su % (tu continente primero; nivel del enemigo si no se sabe su nombre) y el comerciante que lo vende (Comercio o los datos, R44); cada una con «Llévame». En combate espera a que termine la pelea.
- **R22** — «Caza y vende en <zona>: unos N enemigos» en el plan de oro (`Cs.Cazar`): valor esperado por enemigo = lo que soltaron los que ya cazaste (`N.Aprende`, `b[npc]`, desde 8 botines) × lo mejor entre la subasta neta y el comerciante (o `venta` de los datos); por hora con su densidad (pelea 25 s + caminar al siguiente según los puntos de su zona, topado por lo que tardan en volver, `AD.Info.reaparece`). Solo tu continente, ni grises ni élites. Meta «punto» en el centro de la zona y luego vender.
- **R44** — Conseguir compara el precio de comerciante de los datos (`Cs.PrecioDeDatos`: `buyprice / buycount` de `AD.ObjetoInfo`, solo si alguien lo vende; el comerciante más cercano de `AD.Fuentes.vende`). Entra en `Cs.PrecioComerciante` (cuando Comercio no lo vio), así lo usan `MejorCompra`, `Comparar`, `Como`, el costo del plan y «Llévame». Caché por objeto y por tu zona.
- **U48** — Quitar una meta (la X del editor de Mis planes) avisa «Quitaste una meta» con «Deshacer»: vuelve a su lugar con su avance (`Pl.QuitarMeta(id, uid, avisar)`, `Pl.DeshacerQuitar`, `Pl.PuedeDeshacerQuitar`).
- **O28** — Guías guardadas compactas (`Guias.lua`): sin pack, categoría, autor, versión, facción, palabras ni nombre de zona (se rearman con `G.Def` al cargar), con la fecha de su último uso (`t`). Al entrar: las abiertas en una pestaña y tu ruta en marcha cuentan como usadas (`G.MarcarUsadas`, también en `GUIDE_CHANGED`); las que no usas hace 30 días se podan (la ruta sigue: «Seguir» la arma otra vez; la ruta en marcha nunca). Las de antes se compactan solas y su mes empieza hoy. `G.Compacta`, `G.Entera`, `G.Restaurar` (banco).
- **O29** — Rastreador, ListaAviso, Hogar, Cerrar, PaginaPlanes y Senalar oyen el registro de misiones por `N.AlDiario` (con `M.AlDiario(clave, fn)` en Base.lua; sin el núcleo nuevo, el evento de siempre). Senalar sigue con `PLAYER_ENTERING_WORLD` y `PLAYER_REGEN_ENABLED` por su evento.
- **U75** — «/alfa diagnostico» fuera de los avisos de Rutas: «Revisar Alfa» con su botón (`M.AccionRevisar()`) en la guía de oficio, la flecha de Mis planes y Buscar cerca sin motor.
- **U26/U31** — no quedaban en Rutas (`revisar.py`: 0 avisos de texto técnico o sin botón en Rutas). «¿De dónde sale?» en combate queda en espera (U26).

## Para el coordinador
- **Diario.lua:** la firma mira `numFulfilled` y `IsComplete`; un objetivo que pasa a `finished` sin que cambie su cuenta no se ve. En el juego llegan juntos, pero sumar `finished` a la firma lo haría a prueba de todo.
- Pido `N.Viaje.Lugares()` (para «Llévame a…» y Barcos) y `N.Viaje.Cerca(tipo)` (Buscar cerca), ver arriba.
- `docs/SIN-POLESTAR-INVENTARIO.md` quedó reescrito al correr `tools/sin_polestar.py` sin `--contar` (es generado; mismos números de ese momento).
- `prueba_137_mundo`: «V.Lejania no midió» es de Mazmorras (D, `D.Lejania`), no de Rutas.
- `dist9-ah/` es un build mío temporal (la base de hoy con el Rutas de HEAD) para probar que la prueba nueva falla antes; se puede borrar.

## Textos
- Inglés en `src/Alfa_Rutas/Textos.lua` (sección «1.4.9 (paquete A)», 34 claves; y las 3 de U75 cambiadas en su lugar); 7 idiomas en `textos/<loc>/Alfa_1.4.9-a.json` (37 claves). `textos.py estado`: 0 con problemas (las 11 que faltan no son de Rutas).

## Pruebas
- Nueva: `tools/banco/prueba_149_rutas.lua` (13 pasos: NAV ×4, R44, R22, R21, R20, U48, O28, O29, U75). `falla_antes.py`: «sí falla con HEAD»; y con el Rutas de HEAD sobre la base de hoy (`dist9-ah`) fallan los 12 pasos, cada uno por su razón.
- Verdes con `ALFA_DIST=dist9-a`: build, revisar (sin errores; Rutas sin avisos), humo (0/0), `textos.py estado`, `fabrica.py` (0 cambiadas o perdidas) y las escenas de Rutas (ver el informe).

## Revisar en el juego
- Buscar cerca → «Misiones para ti»: la primera vez dice «Buscando…» un momento; luego las de tu nivel junto a ti, y «Llévame» pone la flecha en quien la da.
- Clic derecho en una meta de juntar → «¿De dónde sale?»: el % y la zona de los que lo sueltan; con un comerciante que lo vende, su precio.
- Conseguir oro con unos botines ya hechos en una zona de tu nivel: «Caza y vende en …».
- Quitar una meta en Mis planes → «Deshacer».
- «Toma el grifo» con `nav.travel` apagado (tus vuelos conocidos) y el peligro del camino (la zona que dice el juego).
