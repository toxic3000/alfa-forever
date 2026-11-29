# 1.5.0, oleada 3 · B: lo que el motor aún hacía solo

Detalle por pieza en `oleada3-b1.md` … `oleada3-b7.md`. Aquí: inventario, qué se reescribió, qué puede tirar D,
qué cambia para el jugador y qué revisar en el juego. Build: `ALFA_DIST=dist15-o3b` (ya sin Polestar por omisión).

## Inventario (armado de hoy con el motor, antes de la oleada)

| Parte del motor | ¿Vivo para el jugador? | Reemplazo de Alfa |
|---|---|---|
| Rares (Rares, Detect, Pins) | vivo: avisos, historial, botón de raros, pines | `Alfa_Nucleo/Raros.lua` (`AlfaRaros`), `Alfa_Mundo/RarosPines.lua` (B1) |
| Rares/Toast | ya de Alfa (motor/Alfa) | sin `ns.Rares` (B1) |
| Rares/Options, View | View muerto (Enciclopedia); Options solo la ventana del motor | filas para A (b1) |
| Alts | muerto (escribe `alts.chars`, nadie lo lee; SHOW_ALTS → Bolsas) | quitado (alts.* firmado) |
| Talents | muerto (`T.SOON = true`) | Alfa_Builds; talents.* quitado (firmado) |
| Gear (Tooltip, Bags, Picks, Pesos) | vivo mientras estaba el motor | `N.Equipo` + `Comodidades/Mejoras.lua` (ya existían; solo con el motor fuera); `gear.*` de fábrica ahora en `Alfa_Builds/Puntaje.lua` |
| QoL cedidas (PROPIAS) | muertas en el motor | Alfa_Comodidades (oleada 2) |
| QoL XP | vivo con el motor | `Comodidades/Experiencia.lua` (sin el motor) |
| QoL Space + AlfaBagButton, QuestLoot, BagGlow, Keep, Riding, InstanceTrack, Breath, Spells/ClassSpells, stepInteract | vivos | `EspacioBolsas, Empieza, Bolsas/Botones (M.DelPaso), ParaDespues, Montar, MisionesMazmorra, Aire, Builds/Hechizos, TeclaPaso` (B2) |
| QoL guideNameTarget, UI/NameTargets | muerto (ventana de guía del motor oculta) | quitado (firmado) |
| Maps/FlightTimer | vivo (`AlfaFlightTimer`) | `Comodidades/VueloReloj.lua` (B2) |
| Quests QuestDB/Tracker/Tooltips/SellWarning/DeleteWarning/QuestLevels/Timed/NewQuests | vivos | `Comodidades/MisionesDatos, MisionesGlobo, MisionesAvisos, MisionesNivel, MisionesTiempo` (B3) |
| Quests/Tracker capas del mapa (11 ajustes, apagados de fábrica) | vivas si las prendiste | `Alfa_Mundo/MisionesMapa.lua` sobre N.Pines (B7) |
| Quests BagMarks, nameplateIcons | invisibles / ya reemplazados | quitados (firmado) |
| Quests/Party, UI/PartyPanel, PartyLoot | vivos en grupo | `Alfa_Manada/Grupo, GrupoPanel, GrupoBotin` (`AlfaGrupo`, B6) |
| Lookup Spotter/Sources (líneas del globo, montura) | vivos | `Alfa_Enciclopedia/GloboOrigen.lua` (B3) |
| Maps WorldMap/Reveal/Coords/TravelPins/RouteLines…, Nav Layers/Journey/Nearby/Prompts | vivos en el mapa del juego y el minimapa | `Alfa_Mundo/Destino, LineaJuego, PinesViaje, InfoMapa, ClicMapa, BotonViaje` + `motor/Alfa/Viaje/Fabrica.lua` (B4) |
| Nav planner (Travel, Walk, Transit, Danger, Baked, Upcoming, Handoff, Bridges) | trabajo de fondo / TomTom | N.Viaje; TomTom y SPF fuera (firmado por D) |
| Maps Dungeons, Services, Instances | apagados de fábrica / de fondo | Alfa_Mazmorras, Alfa_Mundo/Servicios; maps.instances*, serviceFilters.* quitados (firmado) |
| UI/Gamepad, GamepadGuide | vivo (navegar ventanas de Alfa) | `Alfa_Nucleo/Mando.lua` (`N.Mando`, B6); acordes y pestaña de teclas sin rehacer |
| UI/JourneyPanel | muerto (dentro de la ventana del motor) | nav.journey* quitados (firmado) |
| Núcleo de la flecha (`Nav/Arrow.lua`, ~600 líneas calcadas) | vivo | reescrito de cero (B5): quedan 9 líneas genéricas iguales |
| Core (Engine, Guides, Automation, Commands, Update…), Theme, UI de guías, Bindings | de A, C y D | — |

## Lo que hice además de los siete ayudantes

- `AlfaBase.MotorTiene(parte)` en `Puente.lua` para la convivencia mientras el motor seguía. Sin Polestar el puente no se
  carga: todas las piezas toman nil como «sin motor» y corren solas.
- **Arreglo:** `Ca.Manda` (Alfa_Comodidades/Calidad.lua) solo daba «sí» a las PROPIAS con `AlfaBase.ComodidadesCedidas`
  (lo ponía el puente): sin Polestar **ninguna comodidad propia corría**. Ahora, sin motor, todas son de Alfa.
- `AlfaTravelButton` se crea al entrar (escondido) para que su tecla siempre tenga botón.
- `VueloReloj.lua`: `UnitOnTaxi` / `N.Cliente.EnVuelo` se leen con `N.Leer` (podían llegar secretos); paso nuevo en
  `prueba_150_o3b_comodidades`.
- Valores de fábrica: `gear.*` (Alfa_Builds/Puntaje.lua), `dungeons.*` (Alfa_Mazmorras/Ajustes.lua). Quitas deliberadas
  (28 rutas) mandadas a D y firmadas. `fabrica.py --sin-polestar`: 901 rutas, 0 perdidas.
- `GloboOrigen.lua`: el local `A` de `C_UnitAuras` se llama `Au` (el contador lo tomaba por el motor). `sin_polestar --contar`: nada sube.
- Puentes 1.5.0: `prueba_133_personaje` (SPELL_CARDS por `N.Reemplazo`), `prueba_149_flecha` (sin `Alfa` ni sus marcos:
  marcos sintéticos en `Cl.MARCOS_ERA`, el muelle de Forever con sus números), pruebas o3b que pedían el puente
  (`MotorTiene` falta = sin motor; «con el motor» se simula).

Más puentes 1.5.0 en pruebas viejas: `prueba_121` (sin `A.Maps`/`A.Nav`), `prueba_127/128/131_manada` (el historial de
raros también en `AlfaNucleoDB.raros.historial`, la misma tabla), `prueba_137_momentos` (SPELL_CARDS por `N.Reemplazo`).

Fallas de `prueba.py` que quedan y no son de B: `prueba_131_manada` paso 4 (`Rutas/MapaGrupo` con el Codex: C),
`prueba_132_ajustes` («Minimapa y coordenadas» en Comodidades: la sección venía de las opciones del motor → A arma la
fila de `maps.minimapButton`, `maps.minimapCoords`), `130_interfaz`/`132_menu`/`134_guias`/`135_*`/`136_ventana`/
`137e_planes` (interfaz y guías: A), las de Rutas (C).

## Pruebas (todas fallan con HEAD)

`prueba_150_o3b_raros` 15/0, `_comodidades` 13/0, `_misiones` 10/0, `_mapa` 10/0, `_flecha` 10/0, `_grupo` 7/0,
`_mando` 6/0, `_misionesmapa` 9/0; `prueba_ajustes` con la migración 7 en sus 3 fases; `prueba_150_flecha` 13/0,
`prueba_149_flecha` 8/0, `prueba_133_personaje` 7/0, `prueba_132_personaje` 10/0. revisar: solo 2 de `Alfa_Rutas/Datos.lua`
(C); humo 0/0; globales 0; textos 0 faltan.

## Para A, C y D

- A: filas de `rares.*` (b1), `nav.mapPlan/nearbyMenu/castPrompt` (b4), `party.*` y `Motor.Mando()` → `N.Mando` (b6),
  el ∞ con `AlfaComodidades.MarcaNueva(q)` (b3).
- C: `RutaGrupo.lua` → `AlfaGrupo.Miembros()`; `Planes.lua:925` → `AlfaComodidades.CostoMontar`; `Ciudad.lua` y
  `Inicio/Recordatorios.lua` → `N.HechizosDeNivel`/`N.PorAprender`; Barcos/CerrarTodo/Entrega/MapaGrupo/RutaGrupo → `N.Pines`;
  `AlfaCerca` sin el Nearby del motor.
- D: el crédito de Polestar de `Nav/Arrow.lua` puede irse (b5); la migración 7 está en `AlfaRaros.TraerDelMotor` (b1).

## Segunda ronda (pedido del coordinador)

- **`/way` propio** (`motor/Alfa/Viaje/Comando.lua`, `P.LeerWay`, `P.Way`, `P.MapaPorNombre`, `P.RegistrarWay`):
  `/way 45.2 67.8`, `/way 45,67`, `/way Bosque de Elwynn 45 67 Texto` (la zona por su nombre del juego, sin
  mayúsculas ni acentos, o un pedazo: «elwynn»), `/way #1429 45 67`, `/way reset`. Se registra al entrar **solo si
  ningún addon cargado tiene ya un `SLASH_*` = «/way»** (TomTom manda). `/alfa way` sigue y lee lo mismo. La lista de
  nombres se arma la primera vez que escribes una zona (nunca al entrar).
- **«Saltar este tramo»** (`motor/Alfa/Viaje/Seguir.lua`: `V.PuedeSaltarTramo`, `V.SaltarTramo`, `V.TextoSaltarTramo`,
  `/alfa skipleg`; `Ruta.lua`: `q.evitar`): un vuelo (su maestro de vuelo de salida), barco/zepelín/tranvía o portal
  (su id), la piedra o un hechizo se deja fuera y el resto se planea sin él desde donde estás; una caminata se da por
  hecha («Dar este tramo por hecho»); a bordo no se puede; con otro destino se olvida. En el menú de la flecha (clic
  derecho, `src/Alfa_Rutas/Flecha.lua`, una línea; el texto lo da N.Viaje). La memoria de rutas distingue lo saltado
  (`P.evitarVersion` en la clave).
- Prueba `prueba_150_o3b_way.lua` (7 pasos, 0 errores; falla con HEAD), incluido un plan de verdad Orgrimmar → Entrañas
  que no vuelve a tomar el zepelín saltado. Textos: `Viaje/Textos.lua` y `textos/<loc>/Alfa_1.5.0-o3b.json`.
- Pruebas viejas sin Polestar: `prueba_116` 7/0, `124` 6/0, `132_cerca` 4/0, `137_anuncios` 19/0, `140_anuncios` 11/0,
  `147_motor` 5/0. Las tres de «0 pasos» sí corrían: contaban con su propio `step()` y `PRUEBA_FIN` decía 0;
  ahora `PRUEBA_FIN(nombre, pasos)` (comun.lua) lleva su cuenta. (Otras escenas de otras áreas dicen «0 pasos» por lo
  mismo: `137b_*`, `137c_*`, `137d_datos`; basta pasarles `pasos`.)

## Para la 1.5.1

- **Acordes del mando** (mantener un botón y apretar otro para una acción de Alfa): sin rehacer; lo guardado en
  `AlfaDB.gamepad.chords` se conserva para cuando vuelvan.
- **Pestaña de teclas del mando** (filas de atajo por acción y capturar un botón del mando): sin rehacer
  (`Options.lua` ya la salta sin `BindingRow`).

## Tercera ronda (lista de D)

- **Marcos de los mapas «e» (error del producto):** sin el puente `Cl.MARCOS_ERA` quedaba vacío y todo punto «e»
  (pines de Mundo, `Geo.DePin`) daba nil. Ahora `Cl.MarcoDeMapa(mapa)` (motor/Alfa/Base/Cliente.lua, también por el
  `__index` de `Cl.MARCOS_ERA`): primero lo medido con /alfa mapas (`AlfaNucleoDB.mapas.marcos`), si no el juego
  (`C_Map.GetWorldPosFromMapPos` en (0,0) y (1,1)); se recuerda por mapa (y «no hay»); en combate no se mide.
  Banco: `tools/banco/marcos.lua` (lo carga `run.py`): los de `tools/mapas.json` si existe; si no, marcos
  **inventados para el banco** (`BANCO_MARCOS_SINTETICOS`, `BANCO_MARCOS_FUENTE`). Nunca los MapFrames del motor.
  Prueba `prueba_150_o3b_marcos.lua` (falla con HEAD); `prueba_149_eta` 8/0.
- **Anuncios y la placa de la flecha (error del producto):** `Kit/Anuncio.lua` buscaba la placa por `N.A.Nav.arrow`
  (sin Polestar, nunca) y con `IsShown` (la placa de una flecha escondida detenía el anuncio). Ahora por `N.Viaje.Flecha()`
  y `IsVisible`. Paso 5 de `prueba_150_o3b_way`.
- **Montar.lua / Builds/Hechizos.lua:** nivel, rango, reputación, dinero y casilla con `N.LeerNumero` (un secreto
  pasaba por `tonumber`). Paso nuevo en `prueba_150_o3b_comodidades`.
- **`/alfa way` sin nada:** quita la flecha y dice cómo se usa (prueba_139_calidad).
- Puentes 1.5.0: `prueba_140_secretos` (AlfaGrupo), `prueba_140_revision2` (destino real de N.Viaje en la placa de la
  piedra), `prueba_150_social` (el historial por la migración 7), `prueba_insignias` (los repartidores de globos
  `On*Tooltip` en `puente_sin_polestar.lua`, como hacía Puente.lua), `prueba_149_eta` (los marcos de N.Cliente).
- No es de B: `prueba_140_revision2` paso 6 «falta EmpiezaConVerbo» (el motor de guías no repite «Ve a» en la etiqueta
  del paso: lo arma AlfaGuia). La fuga de ganchos de `140_dia`: no era mía (la brújula).
