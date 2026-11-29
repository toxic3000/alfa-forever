# 1.5.0 — paquete 5: Mundo, Recolección y la navegación sin el motor

Build: `ALFA_DIST=dist15-mundo` (los dos ayudantes: `dist15-mundo-m` Mundo, `dist15-mundo-r` Recolección).
Textos: `textos/<loc>/Alfa_1.5.0-mundo.json` (99 por idioma: 23 de la navegación, 12 de Mundo, el resto de Recolección).
Pruebas nuevas: `prueba_150_flecha.lua` (13 pasos), `prueba_150_mundo.lua` (13), `prueba_150_recoleccion.lua` (11);
las tres fallan con HEAD (`tools/falla_antes.py`). Detalle de los nodos: `docs/notas-1.5.0/nodos.md`.

`sin_polestar` en mis archivos: **302 → 0** (Mundo 106 → 0, Recolección 16 → 0, `Nav/Arrow.lua` 100 → 0,
`Nav/Alerts.lua` 63 → 0, `Viaje/*` 0). En `Base/Puente.lua` quedan 19, ninguno de navegación (comodidades,
desvíos, `Reemplazar` del coordinador). `--contar`: nada sube.

## 1. La navegación sin el motor

Nada de `motor/Alfa/Viaje`, `Nav/Arrow.lua` ni `Nav/Alerts.lua` le pregunta al Nav del motor. Con el motor cargado
(hasta que el coordinador lo quite), el puente hace lo contrario: **lo que su código le pide a su Nav va a N.Viaje**.

| Qué | Antes (1.4.9) | Ahora |
|---|---|---|
| Destino | `V.Destino` le pasaba la llamada a `Nav.SetTarget` | `Viaje.lua`: capas propias guía / a mano / sostenido (abajo) |
| Caminata | la del motor si iba «al mismo lugar» (`B.MotorCaminaA`) | siempre la red a pie de Alfa (`V.Camino`) |
| Último tramo | `Nav.Sample` del motor derecho al destino (`B.MuestraDirecta`) | `directa` propia: llegada, sonido, `NAV_ARRIVED`, piso, elevador |
| Piso arriba/abajo | `Nav.FloorHint` | `V.Piso()`: tu altura (`V.Altura`, la z de `UnitPosition`) y la del destino; un piso aparte no es «llegar» |
| Horarios | `Nav/Transit.lua` (`B.HorariosDelMotor`) | `V.Horarios()` propio (`Seguir.lua`): lo medido en el muelle sobre el período de las bases |
| Nombres | `Travel.TaxiName/PlaceName` (`B.LugarDelMotor`) | los del juego, lo aprendido del muelle (`GetSubZoneText`) y la zona del punto |
| Pueblos enemigos | `Travel.TakeWarning` | `S.PuebloEnemigo(leg)`: la caminata pasa a 250 yd de un maestro de vuelo de la otra facción → «Pueblo enemigo: %s», una vez por tramo |
| Elevadores | `Nav/Walk.lua` del motor | `src/Alfa_Viajes/Elevadores.lua` (13, de CMaNGOS + VMaNGOS, `tools/viajes.py`): con tu destino en otro piso, la flecha va al elevador y dice arriba o abajo |
| Repaso de cada segundo | el reloj del Nav del motor (`RegisterModule`) | `V.AlRepaso(fn)` (solo con destino) |
| Colores, letra, piel | `Nav.Wash/SetHudFont`, `Theme.SkinKey` | el Kit (`K.Lavado`, `K.Cara`, `K.ClavePiel`): `Arrow.LetraHud` |
| Textos | `ns.T`, `ns.L` (en inglés) | `Tx` = `AlfaViaje._p.T`; el inglés en `Viaje/Textos.lua` (las claves de antes, mismas traducciones) |
| Misión con tiempo | `Quests/Timed.lua` del motor | `Arrow.TextoTiempo()` (`C_QuestLog.GetTimeAllowed` / `GetQuestTimers`) |
| Vuelos que conocías | `Nav.GetKnownTaxiNodes` | lo guardado (`AlfaCharDB.flags.taxi`), una vez |
| Avisos de transporte | `Nav/Alerts.lua` (adaptado de Shortest Path Forever) | reescrito de cero sobre el Kit; mismo comportamiento y ajustes |
| Horarios de la manada | `Transit.encode/decode/Sighted` | `Alfa_Mundo/Horarios.lua` con lo de N.Viaje (versión 2, ver abajo) |
| Pasarle la flecha a Shortest Path Forever / TomTom | `Nav.HandedOff`, `TomTomArrowGuides` | **fuera** (no hacía falta convivir: la flecha de Alfa ya no se esconde por otro addon) |
| `/alfa way x y [nombre]`, `/alfa arrow [show\|hide\|reset]` | del motor (`Nav/Nav.lua`) | propios (`Viaje/Comando.lua`); mientras el motor esté, el suyo manda y va a N.Viaje igual |

### El destino (Viaje.lua)

Tres capas, la flecha va a la de más arriba:
- **guía**: el punto que avisa la guía con `WAYPOINT_CHANGED` (un punto que no es `kind = "manual"`) o `V.PonerGuia(p)`;
  al entrar, `V.Guia().Destino()`.
- **a mano** (`V.Destino`): se suelta al cambiar de paso o de guía (`STEP_CHANGED`/`GUIDE_CHANGED`) salvo `retener`.
  `op.paso`/`op.meta` marcan de qué paso y meta es (para la placa: «4 de 6», «Sube al nivel 30»).
- **sostenido** (`V.Sostener`): encima de todo hasta `V.DejarDeSostener`.
`V.Borrar` aparta el punto de la guía hasta que diga otro. Viajes: `ends = "arrive" | "instance" | "follow"`
(**follow** = seguir a alguien de la manada: no termina al llegar; antes era un parche del motor). `V.Guia(t)`: AlfaGuia
si el punto es suyo (`AlfaGuia.EsMiDestino`), si no la guía del motor por el puente (`B.GuiaDelMotor`: `Destino`,
`OtroPunto` = `CycleSpot`, `Vista` = `GetStepView`, `Guia`).

### El puente (Base/Puente.lua, la parte de navegación)

Se fueron `B.MuestraDirecta`, `B.PisoDelMotor`, `B.MotorCaminaA`, `B.HorariosDelMotor`, `B.TransporteDelMotor`,
`B.LugarDelMotor` y el gancho de `Buttons.WantsHearth` (la piedra de un tramo la pone ya el botón propio de
Alfa_Comodidades/Botones.lua, que lee `V.Tramos`). Quedan, por nombre y hasta que se vaya el motor:
- `Nav.SetTarget/GetTarget/ClearTarget/ReleaseTarget/KeepTarget/IsHeld/Hold/Unhold/MoveTarget/GetTargetWorld/
  GetTargetZoneName/TargetOffset/GetDistance/NextSpot/StartTrip/Trip/EndTrip/BackToGuide` → `N.Viaje` (un solo destino);
  `Nav.arrow`, `Nav.ResetArrowPosition`, `Nav.VentanasDeAlfa`, `Nav.alerts` → los de N.Viaje.
- `B.GuiaDelMotor()` (arriba). `B.NavDelMotor` sigue (Alfa_Comodidades lo usa para saber si el motor está).

### Arreglos que salieron

- **`t[#t + 1], t[#t + 1] = x, y` escribe los dos en la misma casilla** (Lua 5.1): en `V.Camino` (Datos.lua) cada
  punto del camino a pie perdía su y, y en `V.Trazos` (Seguir.lua) los vuelos. El camino propio salía revuelto
  (31 526 yd en vez de 1875 en Durotar). Arreglado; `prueba_150_flecha` paso 11 lo usa.
- Fuera del camino, la flecha buscaba otro cada 2 s y cada búsqueda dejaba ~14 KB (`prueba_145_opt`: 532 KB por
  minuto caminando): ahora las tablas de la búsqueda, el camino y lo que queda son las mismas cada vez y las vueltas
  se leen del texto una sola vez → **33 KB/min** (tope 60); 30 búsquedas, 0,2 KB.
- `V.MundoDestino` se calcula una vez por destino (antes, varias veces por muestra con `C_Map`).
- Sin camino por la red («lejos», «sinDatos»), no se vuelve a buscar cada 2 s en el mismo tramo.

### Horarios propios (Seguir.lua `V.Horarios()`, Aprende.lua)

- `NextDeparture` = lo medido (salida + vueltas del período) o medio período; `NextArrival` = la salida menos lo
  que se queda atracado (`ATRACADO`: barco 25 s, zepelín 25, tranvía 10) solo con la salida medida; `Riding` = a
  bordo, lo que falta del viaje; `Caption` = «Sale en 1:20» (solo medido).
- Lo medido se guarda con su **reino** (`b.reino`): las vueltas dependen de cuándo arrancó cada servidor; lo de otro
  reino no cuenta. Lo de otro (la manada) no pisa lo tuyo de este reino. Al medir, `NAV_TRANSIT(cambios, propio)`.
- `Alfa_Mundo/Horarios.lua`: mensaje `1t|S|2|<id>:<lado>:<salida>:<viaje>;...` (versión 2; la 1 era el formato del
  motor y ya no se lee), solo lo tuyo de este reino de las últimas 6 h. Lo que llega entra con `V.Anotar(..., true)`
  y la tarjeta dice quién lo midió (`V.HorarioDeLaManada`).

## 2. Mundo sin pfQuest, OpenMap ni TerrainWorldMap (ayudante M)

- **Niveles de zona**: fuera la tabla de pfQuest (`Datos.lua`) y su respaldo en `Niveles.lua`; los propios y, mientras
  se calculan, `C_Map.GetMapLevels` (las 3 zonas de Forever, igual). Comparación: la de la 1.4.9 (40 de 43, 22 a ±3).
- **Terreno**: sin fuente propia para los mosaicos del minimapa: la capa se quitó. `mundo.estiloMapa` se sigue leyendo,
  el mapa siempre enseña el arte pintado del juego; la fila «Estilo del mapa» y su engrane se fueron.
- **Mapa continuo (OpenMap)**: `Lienzo.lua` reescrito de cero; ciudades con su borde redondeado propio; la capa de la
  base de zona solo con máscaras propias de `tools/territorios.py` (desde la rejilla de `/alfa mapas`: sin
  `tools/mapas.json` todavía no hay máscaras y entre zonas se ve el arte del continente). La regla de qué zona hay bajo
  un punto, reescrita. `vendor/Alfa_Mundo` borrado.
- **Por descubrir**: `Exploracion.lua` anota por cuenta las piezas que exploró cualquiera de tus personajes.
- **Salidas de zona**: de la red a pie propia (un pin a cada lado donde un camino cruza el borde); portales de `V.Portales()`.
- **La línea de la ruta** (`Trayecto.lua`): de `V.Trazos()`, dibujada con código propio; lo que falta, de `Remaining`;
  el vuelo, `V.TiempoVuelo` menos lo volado.
- `/alfa ir`: solo PNJ que Alfa ya aprendió por nombre. Misiones por color con AlfaDatos. El mapa de Alfa lee solo `N.Pines`.
- Mejoras: **R52** (Peligros solo con AlfaDatos), **R53** (Servicios con las banderas de AlfaDatos + `ServiciosDatos.lua`
  de `tools/servicios.py`: facción de cada PNJ y oficio de 245 de 253 entrenadores), **R54** (capa `mundo.raros`, de
  fábrica sí: «suele volver en ~1 h» y, si lo viste caer, lo que le falta), **C51** (largos de camino por versión de la
  ruta), **C54** (ya iba por N.Cliente; ahora con su prueba), **C13** (con otra versión del juego, un aviso por versión
  ofrece «Medir los mapas»), **C14** (`mapas.py` lee campo por campo, por nombre).

## 3. Recolección sin GatherLite (ayudante R)

- Fuera `Base.lua`, `LICENSE-GatherLite.txt` y el `Catalogo.lua` de GatherLite (reescrito de cero: 61 recursos con
  nombres de Alfa, ids/niveles/objeto de las bases, colores por la regla del juego; lo solo de Forever se aprende).
- Base propia (`tools/nodos.py`, las dos bases, grupos de CMaNGOS, probabilidades de VMaNGOS): 109 ids, 29 813 puntos;
  cobertura contra la base vieja **78,2 %** (85,7 % de lo medible; pesca 37 → 67 %). En 0: las zonas de Forever.
- Motor en 0: «Llévame al banco / al instructor» con la lista propia (con facción), la meta de juntar de la guía por
  AlfaGuia o la flecha, el clic en la flecha por `N.Viaje.OtroLugar`.
- Mejoras: **O60** (los puntos en `src/Alfa_Recoleccion_Nodos/`, a pedido; índice de 31 KB al entrar; nunca en combate ni
  los primeros 6 s), **O61** (índice por zona sin repetidos), **C56** (plata y oro con la probabilidad de las bases),
  **R55** («sin ver aún» con `objetos_mundo` de AlfaDatos, solo si ya está cargado), **R56** (paradas vacías pesan
  menos), **O63** (el pin del minimapa se mueve solo si cambió su píxel).

## 4. Legal y créditos

`tools/legal.py`: fuera los avisos de GatherLite, OpenMap (Mundo) y TerrainWorldMap; dentro los de VMaNGOS/CMaNGOS de
Mundo, Recolección y `Alfa_Recoleccion_Nodos`; `CREDITOS` sin pfQuest, GatherLite ni TerrainWorldMap; `PERMITIDOS` sin
Mundo, Recolección, la flecha ni los avisos (ya no nombran a nadie). `--huellas` y `--creditos` corridos; `legal.py`: 0.
En «Créditos y licencias» (`motor/Alfa/UI/Options.lua`) quité las líneas de GatherLite y TerrainWorldMap.
`tools/empaquetar.py`: `Elevadores.lua` en la lista de `Alfa_Viajes`.

## 5. Pruebas y CPU

`python -I tools/perfil.py --flecha --veces 5` (ms de la flecha en 300 cuadros, mínimo / mediana; basura), el mismo
árbol con mis archivos de navegación como en HEAD contra el de ahora, uno tras otro:

| Escena | Antes | Ahora |
|---|---|---|
| caminando derecho | 5.7 / 6.9 ms, 1913 KB | 5.5 / 5.6 ms, 1908 KB |
| a la torre del zepelín | 7.0 / 7.2 ms, 2268 KB | 5.5 / 5.8 ms, 2161 KB |
| esperando en el muelle | 5.2 / 5.6 ms, 1133 KB | 3.6 / 3.8 ms, 900 KB |
| al maestro de vuelo | 6.4 / 6.6 ms, 2517 KB | 5.7 / 6.0 ms, 2206 KB |

`prueba_145_opt` (un minuto caminando): 33 KB de basura de Alfa (tope 60).



- Nuevas, verdes con `dist15-mundo`: `prueba_150_flecha` (12/0), `prueba_150_mundo` (13/0), `prueba_150_recoleccion` (11/0).
  Fallan con HEAD.
- **Puente 1.5.0 del banco**: `tools/banco/puente150.lua` (lo carga `run.py` tras los addons): cada función de
  N.Viaje (y de `V.Seguimiento()`, `V.Horarios()`, y de `N.Cliente` para Compat) mira, al llamarse, si una prueba vieja
  le cambió su pareja al motor (`Nav.SetTarget`, `Nav.travel.Active`, `Transit.NextDeparture`, `Compat.MapToWorld`...,
  con asignación o rawset) y entonces usa esa. Así las ~25 pruebas viejas de otros paquetes que simulaban la flecha con
  el Nav del motor siguen probando lo mismo. Actualizadas a mano (simulan N.Viaje): `prueba_149_flecha` (combate:
  derecho, de Alfa; nombres del juego por `C_Map`), `prueba_149_eta` (línea recta), `prueba_149_viaje_borde`,
  `prueba_139_flecha`, `prueba_138_avisos`, `prueba_140_mundo` (horarios v2), `prueba_137_rutas`, `prueba_129_rutas`,
  `prueba_139_revision`, y las de los ayudantes (121, 129_lya, 130_lya, 131_rutas, 137c, 138, 140_mundo, 147_recoleccion,
  128_interfaz, 139/140_oficios).
- Verdes (32 escenas de Mundo/Recolección/flecha/viaje, incluidas `prueba_140_dia`, `prueba_141_raton`,
  `prueba_149_flecha` 30/30, `prueba_149_b_mundo`). Fallan igual sin mis cambios (de otros paquetes): `prueba_129_lya`
  (Mazmorras: `Consejos` borrado), `prueba_140_mundo` paso 43, `prueba_139_revision` 5–6 (Rutas), `prueba_145_opt` 15.
  `prueba_149_viaje` «una ruta tardó 20 ms»: el pico lo da el banco con la máquina cargada (la media sube igual en el
  build sin mis cambios); revisar con la máquina libre.
- `revisar.py` 0 errores (el único aviso es de `UI/Picker.lua`), `humo.py` 0/0, `globales.py` 0, `textos.py estado` 0 faltan.

## 6. Lo que queda (sin pareja propia; no se inventó)

1. **`Nav/Arrow.lua` todavía tiene ~500 renglones que vinieron del `Arrow.lua` de Polestar** (el núcleo del HUD: la hoja
   3D, la amortiguación del giro, los estilos, `setMode`, el arrastre); `Alerts.lua` ya se reescribió. Mientras no se
   reescriba, el crédito de Polestar debe seguir. No lo hice en esta oleada por el riesgo de cambiar cómo se ve.
2. **Puertas, puentes y túneles con su letrero**: no hay datos fiables (los nombres de los puntos de CMaNGOS son
   etiquetas en inglés y solo hay unas «Gates of...»): no se hizo.
3. **Elevadores**: solo con la altura del juego (`UnitPosition` z; si Forever da 0, no sale nada) y solo en el último
   tramo (los maestros de vuelo de la red no traen z). Revisar en Cima del Trueno y Entrañas.
4. Texturas de la flecha y de los pines (`Alfa\Media\Nav`, `Media\UI`, `Media\Map`) vienen del motor.
5. `Alfa_Rutas/Barcos.lua` lee los horarios del motor (`M.Motor("Transit")`): cambiar a `N.Viaje.Horarios()` (mismos nombres).
6. `Alfa_Comodidades/Botones.lua`: que escuche `ALFA_VIAJE_RUTA` (hoy Seguir emite también `FLIGHT_MARK_CHANGED` para despertarlo).
7. AlfaGuia (paquete 1): pasar `{ paso = i, meta = j }` en `V.Destino` y dar `OtroPunto(t, i)` y `Vista(i)` con `goals`
   (t, progress, xpLeft, level) para la placa de llegada; su `Destino()` devuelve varios valores (N.Viaje no lo usa).
8. Mundo pide `V.RedAPie(fn)` (las salidas de zona usan `AlfaViaje._p.PrepararCaminos` mientras).
9. «Créditos y licencias»: la línea de OpenMap ya solo vale por Alfa_Manada; la de pfQuest, por los datos del motor.
10. `docs/MAPA.md`: `python -I tools/mapa.py` al juntar (archivos nuevos). `src/Alfa_Bienvenida/Pasos.lua` todavía ofrece
    el terreno del mapa (no hace nada). `tools/build.py` 163–183: el bloque de `Base.lua` y el de `vendor/` ya no hacen nada.

## 7. Revisar en el juego

1. Un viaje con vuelo y barco: la tarjeta del grifo, «Toma el barco a …», la cuenta (medida tras esperar una vez en el
   muelle) y la placa al llegar. El aviso del barco 30 s antes (Ajustes > Guía > Flecha y rutas > Por el camino).
2. Cima del Trueno desde abajo con un destino arriba: la flecha va al elevador y enseña el glifo de subir.
3. Caminar por un pueblo de la otra facción (Costa Sur con la Horda): «Pueblo enemigo: …» unos segundos.
4. `/reload` a bordo; la flecha sigue en el mismo tramo.
5. Una misión con tiempo: la cuenta bajo la distancia.
6. Con la ventana de guía del motor: clic en una meta del paso → la flecha va ahí; el paso siguiente la suelta.
