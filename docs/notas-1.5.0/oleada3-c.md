# 1.5.0, oleada 3 — C · Rutas y datos

Build: `ALFA_DIST=dist15-o3c` (el ayudante de oficios: `dist15-o3c-of`; los dos se pueden borrar al cerrar).
Textos: `textos/<loc>/Alfa_1.5.0-o3c.json` (los de oficios); tres textos que decían `Alfa_Codex` pasaron a
`Alfa_Datos` con `tools/renombrar_texto.py` (su inglés y sus 7 idiomas). Falta `tools/textos.py generar` (quien junta).

`tools/sin_polestar.py --contar`: **Alfa_Rutas 335 → 0** (todo `src/` en 0). No se corrió `--aceptar`.

## 1. Cada familia del motor y lo que la reemplaza

| Motor | Ahora | Dónde |
|---|---|---|
| `Codex.Quest/Npc/Object/Item/Name/IsLoaded/Load/NeedGroup/Each/WithRole` | **`M.BD`** (`Rutas/Datos.lua`, nuevo): los registros con la forma de siempre (`title`, `level`, `minLevel`, `start`, `end`, `objectives`, `rewards`, `choices`, `pre`, `preAny`, `spawns`...) armados de AlfaDatos; los nombres del juego (`AD.Nombre`, lo que falta se pide). Lo de adentro de una mazmorra trae `instance` y sus lugares en `dentro` (nunca en `spawns`: la flecha no va al plano de adentro desde fuera). `ConRol` entiende `banker`, `auctioneer`, `innkeeper`... (banderas), `class:MAGE` (`AD.Instructores`) y `trainer:<línea>` (`AD.Oficio`); `Each("object")` = los objetos del mundo con info (buzones). | Indice, Plan, Cadena, Cerrar, Circuito, Grises, Grupo, Recoger, Vuelta, IrMision, MapaGrupo, Nivel, Ciudades, Cerca |
| `QuestDB` (lo de Forever) | AlfaDatos (lo aprendido entra por `datos.py`); lo que aún no se aprendió: el registro del juego (`C_QuestLog.GetQuestObjectives`) | Disponible, Ligero, EnBanco, Escolta, RutaGrupo |
| `Lookup.Nearest/QuestEnd/QuestFor/SpawnZ` | `BD.Cerca` (línea recta, `M.LineaRecta`), `BD.FinDe` (el de tu lado más cerca; uno de la otra facción solo si no hay otro, `hostile`), `BD.ParaQuien`, `BD.Altura` | Indice |
| `Lookup.Sources/BestSource` | `Plan.FuentesObjeto` (propio: suelta / vende de tu lado / cofre / misión del catálogo, lo que puedes primero) | Plan (tramo «objeto») |
| `Lookup.ProfessionName` | `N.Cliente.NombreOficio` | Plan |
| `Search.Fold` | `M.Plegar` propio (sin acentos, cirílico, sin signos) | Base |
| `Search.Query` | `AlfaEnciclopedia.Resultados` (nombres del juego en tu idioma) | VistaPlanes; Conseguir (ayudante) |
| `Dungeons.List/Quests/Get/Entrance/Load` | `BD.MazmorraDeMision` (las `misiones` de `AD.Mazmorra`, clave de `AlfaMazmorras.Clave`), `BD.EntradaMazmorra` (`AlfaMazmorras.Lista().entrada`, nuevo campo; o `AD.EntradaMazmorra`) | Indice, Planes, VistaPlanes |
| `Dungeons.PlanStops` | `Plan.OrdenSimple` propio: por zonas (la que menos espera de otra zona), dentro de cada zona lo más cerca y las entregas al final; luego mejora moviendo paradas sin romper dependencias, zonas ni «entregas al final» | Plan, Cerrar |
| `Levels.Share/MobXP/LEVEL_XP/MAX_LEVEL` | **`M.XP`** (`Datos.lua`): `Parte`, `Enemigo`, `Nivel`, `Max`. La misma regla que `tools/guias.py` (`factor_mision`, `xp_muerte`, `diferencia_cero`) y la tabla de las bases (`player_xp_for_level`): **`tools/prueba_datos.py` compara las dos** (3 casos nuevos) | Base, Indice, Nivel, Plan, MotorPasos |
| `Nav.nearby` (Find/Go/Fits/KINDS) | **`M.CercaBuscar`** (`Rutas/CercaBuscar.lua`, nuevo): quién es qué de `AD.Info` (banderas), lo que vende (`AD.Vende` + `ObjetoInfo`: comida/agua, componentes, flechas, balas, armas a distancia), instructores de clase y de oficio (`AD.Oficio`), buzones (`obj_info` «buzon»); nunca de la otra facción ni de adentro de una mazmorra; lo más cerca en línea recta y, de los 4 mejores, `N.Viaje.Estimar`. El índice se arma una vez, la primera búsqueda, fuera de combate | Cerca |
| `Nav.GetTravelData`, `Nav.travel.TaxiName/PlaceName` | `N.Viaje.LugaresDeViaje()` / `Portales()` / `Nodo()` / `NombreLugar()`; el punto al mapa con `BD.EnMapa` | Barcos, Viaje |
| `Nav.travel.WalkCostHook/Replan` | **`N.Viaje.VelocidadDePlan`** (gancho nuevo en `motor/Alfa/Viaje/Ruta.lua`: la velocidad con que se piensa el camino); rehacer = `V.Mover` al mismo destino | Montura |
| `Nav.arrow` / `ResetArrowPosition` / `GetMode` | `N.Viaje.Flecha()` / `RestablecerFlecha()` | Flecha, Rastreador |
| `Pins.SetLayer/ClearLayer` | `N.Pines.Capa/Limpiar` | Barcos, CerrarTodo, Entrega, MapaGrupo, RutaGrupo |
| `Party.Members` | `AlfaGrupo.Miembros()` (B); si no, `N.Grupo.Miembros`; si no, `AlfaManada.MisionesDe` | RutaGrupo |
| `Gear.QuestPick/GainText/IsEnabled`, `UI.GearPick`, `ItemDB.*` | `N.Equipo` (`Comparar`, `EsMejora`, `Puntuar`, `TextoGanancia`, `Activo`; `gear.rewards`); las recompensas de `BD.Mision(q).choices` o del registro del juego; la calidad con `C_Item.GetItemQualityByID` o el catálogo | Recompensa |
| `QoL.Spells.NewAt` | `N.PorAprender` (lo que Alfa leyó en tu instructor) | Ciudad |
| `QoL.Riding.EffectiveCost` | `AlfaComodidades.CostoMontar(1, facción)` | Planes |
| `QoL.Flight.node` | `AlfaComodidades.Vuelo()` | Vuelo |
| `QoL.XP.GetStats` | `AlfaComodidades.Experiencia()` | Nivel |
| `Maps.GetZoneLevels` | `AlfaMundo.NivelesZona` (y `C_Map.GetMapLevels`) | Peligro |
| `A.version` | `N.version` | Confirmar |
| `CODEX_LOADED` / `QUESTDB_LOADED` | `ALFA_DATOS_LISTOS` (nuevo, lo emite `AlfaDatos` al cargar) | Nivel, MapaGrupo, Disponible |
| Guías de oficio de Polestar (10 llamadas) | datos propios de oficios (ayudante, abajo) | Oficios, OficiosCrear, OficiosJuntar, Conseguir |
| `M.Motor`, `M.A` | fuera (ya nadie los usa) | Base |

Integración pedida en `mundo.md`:
- **AlfaGuia → N.Viaje**: `V.Destino(..., { paso = i, meta = j })` (MotorFlecha); **`AlfaGuia.OtroPunto(t, i)`** (el siguiente lugar de una meta con `spots`); la vista trae `spots` y, en una meta «subir», `level` y `xpLeft` (`P.XPFalta`, con `M.XP`) para la placa de llegada.
- **`V.RedAPie(fn)`** en `motor/Alfa/Viaje/Datos.lua` (lo usa `Alfa_Mundo/Entradas.lua`).
- `Barcos.lua` ya usa `N.Viaje.Horarios()`; además ya no carga la red de viaje al entrar (solo al abrir el mapa: `Bc.Abrir`), y así no deja el reloj de muestras de N.Viaje armado desde Rutas (`prueba_129_optim`).

Otros arreglos que salieron:
- «Buscar cerca»: sin capa de pantalla completa que atrape el clic (`prueba_141_raton`): un clic fuera lo cierra (`GLOBAL_MOUSE_DOWN`).
- Sin lugar en los datos ya no es «dentro de una mazmorra»: solo lo que tiene sus lugares en una (`instance`). Lo demás es «sin datos» (la misión entra al plan sin flecha a ese objetivo). Arregla «Cerrar mis misiones» con 1027 (el Pomo de hierro no tiene lugar en las bases).
- La fuente de un objeto de misión es la que menos tarda (camino + 100/% por intento), no la de más %: el plan ya no cruza de zona por un 40 % cuando hay un 20 % al lado.

## 2. Cambios de formato de datos

- **Ninguno en `Alfa_Datos`** (ESQUEMA sigue en 4).
- **`Alfa_Datos_Objetos`: ESQUEMA_OBJETOS 1 → 2** (ayudante de oficios): `recetas` gana los campos 9-12 (la enseña un instructor, su costo en cobre, se sabe al aprender el oficio, su recarga en s); los encantamientos (efecto 53) son recetas con `objeto` 0; tipo nuevo **`oficios`** (por línea: instructores de Aprendiz;Oficial;Experto;Artesano y el libro de cada rango). `datos.instructores()` y `BUILD = 5875` en `tools/datos.py`; `AD.RecetasDe(oficio)`, `AD.Oficio(oficio)`, `AD.Receta(...).instructor/alAprender/recarga`. `integridad.py` 0, `prueba_datos.py` 63/0, `legal.py --huellas` corrido (hay que volver a correrlo si alguien regenera).
- `AlfaMazmorras.Lista()` trae también `entrada` ({ map, x, y, f } | nil).

## 3. Lo que pierde el jugador (y lo propio de Forever)

- **Misiones de Forever (≥ 30000) que Alfa aún no aprendió**: Rutas no sabe sus previas, su nivel mínimo, sus excluyentes ni su límite de tiempo (antes los daba la base del motor). No se cierran por eso (Disponible), no entran al índice de Mis rutas ni a los planes de XP/oro (no hay registro), y en tu registro: los objetivos de objeto salen del juego (`GetQuestObjectives` con `objectID`), el tiempo de `C_QuestLog.GetTimeAllowed` una vez aceptada. Se recupera al aprenderlas (`Aprende.lua` → `aprende.py` → `datos.py`).
- **PNJ de Forever (≥ 200000)** sin aprender: sin lugar para la flecha ni para «Buscar cerca».
- **Lugares que no están en las bases** (como el Pomo de hierro, objeto 19021): sin flecha a ese objetivo (antes el Codex del motor traía el punto).
- **Escolta**: sin texto de la misión (aceptada sin ventana), saber si tiene un «suceso» antes de aceptarla ya no es posible (lo da el registro una vez aceptada).
- **«Buscar cerca»**: «Mercancías generales» se reconoce por lo que vende (comida, agua y 6+ cosas de todos los días), no por su título; el título de cada vendedor («Keina (Arquera)») ya no sale.
- **Recompensas**: la de una misión de Forever sin aprender, solo si está en tu registro.
- **Orden de los planes**: el planificador de paradas del motor se fue; el propio va por zonas con la misma regla de entregas al final (pasa `prueba_139_misiones` entera).
- **Costo de montar**: el de Comodidades (`CostoMontar`); sin Comodidades, 100 de oro.
- **Oficios** (ayudante): no se ofrecen recetas que solo caen o salen de misiones (ni el libro de Cocina Artesano de misión: Cocina 225-300 sin plan); sin pasos de misiones de oficio ni puntos de bestias por zona para Desuello (solo nombra zonas de su nivel); el instructor de una receta se aproxima por los de su rango; la línea «antes la guía clásica pedía N» ya no sale; la búsqueda de Conseguir encuentra solo los nombres que el juego ya conoce.
- **El grupo**: lo que lleva un compañero sale de `AlfaGrupo` (B); sin él, solo de los lobos de tu hermandad.

## 4. Pruebas

- **Nueva `prueba_150_o3c_rutas.lua`** (10 pasos: M.BD, mazmorras, M.XP, orden propio, Buscar cerca, Barcos y Llévame, recompensas con N.Equipo, montura, AlfaGuia en N.Viaje): **0 errores; falla con HEAD** (`tools/falla_antes.py`: «sí falla», 25 líneas).
- **Nueva `prueba_150_o3c_oficios.lua`** (ayudante, 7 pasos): 0; falla con HEAD.
- **Puente del banco `tools/banco/puente150_rutas.lua`** (lo carga `run.py` tras los otros puentes): cada pieza propia de Rutas, al llamarse, usa la falsa que una escena vieja le puso al motor (`A.Codex`, `A.Lookup`, `A.QuestDB`, `A.Dungeons`, `A.Levels`, `A.ItemDB`, `A.Gear`, `A.Nav.nearby`, `A.Nav.GetTravelData`/`travel`, `A.Pins`, `A.Party`, `A.QoL`, `A.Maps`). Así las escenas viejas siguen probando lo mismo sin bajar ninguna revisión.
- Puente 1.5.0 dentro de escenas (sin quitar revisiones): `prueba_rutas` (el Pomo sin lugar en las bases; 1028 con M.BD), `prueba_130_rutas` (los datos de Alfa cargados), `prueba_132_rutas` (la base ligera de mentira con la forma de AlfaDatos), `prueba_129/131/142_rutas` (la vista del paso del motor → `AlfaGuia.Vista/Guia`), `prueba_139_misiones` (Elwynn y Crestagrana en el mundo; la capa en N.Pines), `prueba_143_rutas` (rehacer el camino = `N.Viaje.Mover`), `prueba_149_rutas` («Revisar Alfa» sin el buscador de Rutas).
- Verdes con `dist15-o3c` (sin Polestar): prueba_rutas, 127/128/129/130/131/132/133_rutas, 132_cerca, 137_rutas, 139_misiones, 141_raton, 142_rutas, 143_rutas, 147/148/149_rutas, 150_o3c_rutas, 150_o3c_oficios, 150_rutas_datos, 150_planes, 128/129/130/131/133_manada, 139/140_oficios (ayudante).
- `revisar.py` sin errores; `humo.py`; `textos.py estado` 0 con problemas; `globales.py` 0; `fabrica.py --sin-polestar` 0 cambiadas; `prueba_datos.py` 63/0.
- Ver el final (sección 6) para lo que quedó por correr o fallando.

## 5. Para revisar en el juego

1. «Buscar cerca» (posada, banco, buzón, subasta, tu instructor, uno de oficio, comida, flechas): el de tu lado más cerca, con su nombre del juego; la primera búsqueda sin tirón.
2. «Cerrar mis misiones» con misiones en 2-3 zonas: cada zona de una vez y las entregas al final de cada zona; una misión de mazmorra va a «Para después».
3. «Llévame a…»: vuelos, posadas, muelles, tranvía y portales de tu facción, con sus nombres; los barcos en el mapa del mundo (abrir el mapa carga la red la primera vez).
4. La flecha «a pie o en montura» (clic derecho): con «montura» a pie, el camino prefiere cabalgar.
5. La placa de llegada de un paso de área («4 de 6», «Siguiente lugar» lleva al otro lugar) y de un paso «Sube al nivel N» (lo que falta).
6. «¿Qué recompensa me conviene?» en tu registro y «Elige: …» bajo una entrega.
7. Una misión de Forever: que no truene nada sin sus datos (y lo que aprende Alfa al jugarla).
8. Las guías de oficio (ayudante): instructores y vendedores de tu facción, Cocina Experto con su libro, Encantamiento con encantamientos.

- AlfaGuia: `AlfaGuia.EmpiezaConVerbo(t)` (MotorPasos.lua, propio): «Ve a Ve a la posada» nunca sale; reconoce el «Ve a %s» de tu idioma, los de los 10 idiomas de Alfa y una lista de verbos (`prueba_140_revision2` paso 6 lo usa).
- **Bucle sin fin arreglado** (`prueba_140_misiones` se cortaba a los 300 s, también antes): la vista del paso pedía el nombre de un objeto, el juego contestaba al momento, el aviso repintaba la vista y se volvía a pedir. Ahora una vez por objeto (`P.pedidos`, MotorPasos.lua). Y una guía de oficio se arma una vez por id y sesión (Oficios.lua `revisarAbierta`).
- Puente 1.5.0 en más escenas: `prueba_140_depuracion` (el Codex de mentira en «Alfa»; lo de «partes sin leer» con `RETIRADO`: un solo paquete; y la regla nueva: sin lugar = sin datos, de una mazmorra = dentro), `prueba_139_misiones2`, `prueba_141_misiones`, `prueba_humedales` (Humedales/Crestagrana en el mundo; dos misiones de Forever **aprendidas** por `Aprende.lua` en vez de la base del motor), `prueba_139_oficios` (esconder las guías de Polestar: `RETIRADO`), `prueba_143_oro` (los nombres de los objetos los da el juego), `prueba_141_materiales` y `prueba_142_economia` (sin marcos «de la época» del motor: el mundo por C_Map), `prueba_140_misiones` (GearPick del motor -> Recompensa por el puente).

## 6. Lo que queda (no es de Rutas, o pide decisión)

1. **`prueba_141_materiales`**: 1 error («elegir otra zona no armó la ruta en esa zona»): es `Alfa_Recoleccion/Llevar.lua` (otra zona en otro continente); no se tocó.
2. **`prueba_129_optim`**: el reloj suelto ya no es de `Rutas/Barcos.lua` (no carga la red de viaje al entrar); ahora lo arma `Alfa_Mundo/PinesViaje.lua` (la misma causa: carga Alfa_Viajes al entrar y N.Viaje arranca su reloj de muestras).
3. **`prueba_137e_planes`**: el GuideFrame del motor se borró (A).
4. **Misiones de Forever sin aprender**: decidir si basta lo aprendido (como hoy) o si la manada debe compartir quién recibe cada una (Red `g` ya existe en `Alfa_Manada/Aprende.lua`).
5. `tools/textos.py generar` (los 3 textos `Alfa_Codex` -> `Alfa_Datos` y los de oficios).
6. `src/Alfa_Rutas/Pagina.lua` pasó de CRLF a LF (no fue C: otro agente).
7. `prueba_150_motor_guias` «costo» (tope 0,55 ms) sale 0,49-0,94 ms con la máquina cargada; el mismo `MotorPasos.lua` de HEAD da lo mismo en A/B (no es de C): revisar con la máquina libre.
