# 1.4.9 — paquete D (Mazmorras, Enciclopedia, Builds, Bolsas)

Build: `ALFA_DIST=dist9-d`. Textos nuevos: `textos/<loc>/Alfa_1.4.9-d.json` (28 claves; el inglés en el `Textos.lua` de Mazmorras y Bolsas). Falta `tools/textos.py generar` (lo hace quien junta).

## Migración (navegación, mapas y raros)

`tools/migrar.py` en las cuatro carpetas: 10 cambios automáticos (`Enciclopedia/Ventana.lua` y `Builds/Avisos.lua`: `Nav.SetTarget/StartTrip` → `N.Viaje.Destino/Empezar`). A mano:

| Antes (motor) | Ahora (propio) | Dónde |
|---|---|---|
| `Dungeons.GuideTo(key)` | `D.GuiarEntrada(key)` (= `N.Viaje.Destino(..., parada "dungeon", aviso)` + `N.Viaje.Empezar(t, nombre, "Mazmorra"/"Banda", "instance")`) | `Mazmorras/Datos.lua`, `Plan.lua` (`P.Entrada`) |
| `Dungeons.GuideToPoint(p, nombre)` | `D.Guiar(punto, etiqueta, parada, aviso, que)` | `Plan.lua` (`P.Llevame`) |
| `Dungeons.HandinPlan(key)` / `HandinText(plan)` | `P.PlanEntrega(key)` / `P.TextoEntrega(plan)`: misiones de la página en tu registro; lista para entregar = `N.Cliente.ListaParaEntregar` (o sin objetivos ni en la página ni en el juego); quien la recibe = el lugar de la página, si no el de `AlfaDatos.Mision(id).fin` más cerca de ti (solo si los datos ya están: no se cargan aquí) | `Plan.lua` |
| `Dungeons.ShowOnMap(key)` | `D.VerEntradaEnMapa(key)` (`N.Cliente.AbrirMapa`; en combate, al terminar la pelea) | `Vista.lua` |
| `Dungeons.EnemyEntrance/EnemyCapital` | `D.EntradaEnemiga(key, lado)` / `D.CapitalEnemiga(key, lado)` (tabla propia `D.TIERRA`, 4 mazmorras, textos propios) | `Datos.lua`, `Vista.lua` |
| `A.DirectTravelCost(a, b)` | `D.Lejania(a, b)` (línea recta a 7 yd/s con `N.Cliente.MapaAMundo`; otro continente = `D.OTRO_CONTINENTE` 3600 s) | `Vista.lua` |
| `A.PlayerPoint()` | `D.Aqui()` (Mazmorras) / `M.Aqui()` (Enciclopedia: `Base.lua`), con `N.Cliente.PosicionEnMapa` | `Vista.lua`; `Catalogo`, `Coleccion`, `Fichas`, `Pagina` |
| `Maps.GetZoneLevels(id)` | `M.NivelesZona(id)` → `N.Zonas.Niveles` (Núcleo) | `Enciclopedia/Fichas.lua`, `Ventana.lua` |
| `Nav.nearby.Go(clase)` | `AlfaCerca.Ir(clase)` («Buscar cerca» de Alfa_Rutas) | `Bolsas/Sugerencias.lua` |

`D.Entrada(key)` da la entrada del diario o, si el diario aún no cargó, la guardada en la cuenta (`mazmorras.entradas`): «Llévame a la entrada» ya no depende del motor.

**Entradas por areatrigger:** no se pudo sin tocar lo de otro. `AD.Mazmorra(id)` todavía no trae entrada (solo jefes de lo aprendido), y los portales de `Alfa_Viajes` (`portales`: el areatrigger de ida, con el continente de destino = el mapa de la instancia) solo se leen por `AlfaViaje._p`, que «no es para los módulos». **Para el coordinador:** un `N.Viaje.Entrada(mapaInstancia)` (o `AD.Mazmorra(id).entrada`) que devuelva el `a` de los portales cuyo `b.c` sea ese mapa (varias alas: varios). Con eso, `D.Entrada` lo usa primero (una línea).

**Trampa del conteo (otra vez):** en `Enciclopedia/Coleccion.lua`, `filaNpc` quedó con una sola parte del motor (`A.Lookup`) y pasó a contarse como «accesor» (subían `Lookup.ir/punto/texto/titulo/valor`). Se arregla con un ayudante que no devuelve nada (`masCerca(spawns, out)` llena `out.s`, `out.t`).

### `sin_polestar.py` (por módulo, HEAD → ahora)

| Módulo | Antes | Ahora | Navegación | Mapas | Raros | Queda de navegación |
|---|---:|---:|---|---|---|---|
| Mazmorras | 105 | 99 | 8 → 6 | 0 | 0 | `Pins.SetLayer/ClearLayer` en `Capa.lua` (minimapa) |
| Enciclopedia | 179 | 160 | 22 → 9 | 6 → 0 | 5 → 5 | `Pins.*` en `Ventana.lua`; `Rares.History/Key` en `Fichas.lua` (`ultimaVez`) |
| Builds | 46 | 41 | 5 → 0 | 0 | 0 | — |
| Bolsas | 52 | 50 | 2 → 0 | 0 | 0 | — |

Datos: Mazmorras 93 → 89 (fuera `EnemyEntrance/EnemyCapital/GuideTo/HandinPlan`), los demás iguales. Ninguna parte sube por estos cuatro (`--contar` dice SUBE «src: Motor de guías 424 → 427»: no es de estas carpetas, sus conteos de Engine/Guides no cambiaron).

**Sin pareja propia todavía (no se inventó aquí):** `Pins.*` (→ `N.Pines`, paquetes B/E) en `Mazmorras/Capa.lua` y `Enciclopedia/Ventana.lua`; `Rares.History/Key` (el historial de raros del motor; la 1.5.0 lo pasa a claves propias con la migración 7) en `Enciclopedia/Fichas.lua`. Lo demás de `Dungeons` (List, Bosses, Quests, PickupPlan, PickUp, HandIn, ObjectiveText, Art…) es de **datos** y sigue.

## Mejoras

### Mazmorras
- **R39** (`Datos.lua`): el fin de cada jefe por `ENCOUNTER_END` busca también por el PNJ del encuentro (`D.NpcDelEncuentro`: `AlfaDatos.JefeDeEncuentro`, o lo aprendido en `jefesNpc`) y, si ni el mapa ni el encuentro dicen la mazmorra, en todas por su PNJ. El nombre del encuentro solo se compara si no es secreto. Así la vuelta (`Crono.Fin`) termina aunque el encuentro no esté en la lista y el nombre llegue secreto.
- **C46** (`PinJefe.lua`): los nombres aprendidos van en `mazmorras.jefesNombres[idioma]` (`Pj.Nombres()`); lo de antes (`jefesNombre`, sin idioma) pasa una vez al idioma de ahora y se borra. `Pj.Validar` repasa todos los idiomas.
- **C47** (`PinJefe.lua`): `Pj.AprenderBlanco` reconoce al jefe por el PNJ de su GUID (lista de jefes); el nombre solo si se puede leer. Con el jefe hallado, su encuentro queda aprendido (`jefesNpc`) si los datos no lo tienen.
- **R29** (`ParaMi.lua` + `EnVivo.lua`): al apuntar a un jefe (fuera de combate, una vez por jefe y entrada), «Suelta X para una misión que no tienes» (`AD.Botin` con `mision`, `AD.PideObjeto`; solo misiones que no llevas ni hiciste) con «Ver la misión» (Enciclopedia). Los índices de los datos se piden al entrar a la mazmorra (`AD.PrepararIndices`, en lotes); mientras no estén, no se dice nada. Ajuste `mazmorras.paraMi`.
- **R40** (`Cotejo.lua`): tras «Prepárame» o «Llévame a la entrada», un reloj (`N.Cada("mazmorras.revisarEntrada", 3 s)`, solo mientras vas hacia una entrada) mira si llegaste (≤ 90 yd); una vez por visita, «Antes de entrar a X» con lo que falta: misiones que aún puedes tomar, equipo/bolsas/comida (`AlfaInicio.Faltas`), lo recomendado y `Co.Faltas`. Ajuste nuevo **`mazmorras.revisarEntrada`** (sí): ruta nueva en la fábrica (sin migración: nadie lo tenía; `fabrica.py --aceptar` al juntar).
- **U55** (`MapaDentro.lua`): la línea de abajo dice corto «Tu lugar en el plano es aproximado.» (o «El juego no dice dónde estás aquí dentro.») y el porqué largo va en el globo de «¿Por qué aproximado?»; una línea de leyenda y controles (flecha/huella, calavera, palomita, rueda, arrastrar, clic).
- **U56** (`PinJefe.lua`): sin botín conocido, «Buscar en la Enciclopedia» (la ficha del PNJ o su nombre buscado); «Lo aprendo cuando lo enfrentes» se queda para el jefe que no se sabe quién es.
- **U57** (`MapaDentro.lua`): la primera vez en una mazmorra (por cuenta, `mazmorras.mapaOfrecido`), si el juego trae su plano, un aviso «Primera vez en X» con «Ver el mapa» (con Lya a la vista lo dice ella, `K.Aviso`). Nunca en combate, con `N.AlLibre`.
- **U26**: «Ver en el mapa» (la entrada) en combate abre al terminar la pelea. Los demás «Se puede al salir de combate.» de estas carpetas se quedan a propósito: reiniciar la instancia, comprar espacio en el banco, vender/acomodar/lotes (gastan o venden), el menú del clic derecho de la Enciclopedia (se abre en el cursor) y la ayuda del Legado (solo informa).
- **U31/U75**: `revisar.py` no avisa nada de estas cuatro carpetas.

### Enciclopedia
- **R59** (`Origen.lua`): sin el Codex (o si no conoce el objeto), «Cómo se consigue» sale de `AlfaDatos.Fuentes` (`O.DeDatos`): lo sueltan (con %), de jefe (rango de jefe o con botín de jefe en los datos) o de raro (`AD.Info().rango` 2/4), objetos del mundo, vendedor; la facción por la zona del primer lugar de cada uno. Nunca en combate. Sin Codex ni datos no se guarda (puede llegar después).

### Bolsas
- **O41** (`Datos.lua`): `D.LineaCuadro(id)` guardada por id con la firma de la cuenta (suma de `r.v` y cuántos personajes) y lo de la subasta; tope 300; se olvida al cambiar el estilo. 51 veces el ratón = 1 conteo.
- **O42** (`Comparar.lua`): `Co.Linea(link)` guardada por enlace hasta `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`, `CHARACTER_POINTS_CHANGED`, `ALFA_EQUIPO` o el estilo; sin respuesta no se guarda (el juego puede no tener el objeto aún).
- **O43** (`Datos.lua`): `D.EnlaceUtil(link)`: el enlace se guarda solo si trae encantamiento, gemas, sufijo, número único o bonos (no cuenta el nivel de quien lo enlaza). `D.Enlace(rec)` / `M.EnlaceDe(rec)` lo rehace del id (`GetItemInfo`, o `item:id`) para el cuadro y el clic de las fotos, el nivel y la flecha de mejora, y «Todos». Lo guardado de antes no se toca (se achica con cada foto nueva).
- **U64** (`Ventana.lua`): «Personajes», «Conjuntos» y «Separar» dicen su nombre si sobra lugar (de derecha a izquierda, sin agrandar nunca la ventana: `anchoCabecera` se mide con todos compactos) y un botón de leyenda (`ic-info`) con qué es cada marca.
- **R47** (`ParaMisiones.lua`): `Pm.PideMision(id)` (`AD.PideObjeto` + tu registro + `AD.Elegible`) y `AlfaComodidades.Proteger("mision", …)` como el candado: la venta de chatarra y las marcas de Alfa nunca venden lo que pide una misión que llevas o puedes tomar. Guardado por objeto hasta que cambie tu registro (`N.AlDiario`), tu nivel o entregues una. Nunca en combate; sin datos no se adivina. (Si los índices de los datos no están, `AD.PideObjeto` los termina de una vez: pasa una sola vez por sesión, fuera de combate, al hablar con un comerciante.)

## Pruebas
- Nuevas: `prueba_149_d_mazmorras.lua` (11 pasos: el viaje propio sin `GuideTo/GuideToPoint/HandinPlan/ShowOnMap/EnemyEntrance/DirectTravelCost/PlayerPoint`, R39, C46, C47, R29, R40, U55, U57, U56) y `prueba_149_d_bolsas.lua` (8 pasos: `AlfaCerca`, O41, O42, O43, U64, R47, R59).
- Cambiadas: `prueba_148_d_mazmorras.lua` (los nombres por idioma: `Pj.Nombres()`), `prueba_146_mapa_botin.lua` (con el jefe de la lista, el blanco deja su encuentro aprendido: `"aprendido"` vale igual que `"nombre"`), `prueba_139_modulos.lua` (la línea corta y «¿Por qué aproximado?»).

## Para revisar en el juego
- «Llévame a la entrada» (Minas de la Muerte, Sima Ígnea): la flecha, el viaje que termina al cruzar el portal, el aviso de tierra enemiga para la otra facción.
- Llegar a la entrada tras «Prepárame»: el aviso «Antes de entrar a…», una sola vez.
- Apuntar a VanCleef sin la misión de los pañuelos: «Suelta … para una misión que no tienes».
- La cabecera de Bolsas angosta y ancha (nombres que aparecen y desaparecen sin cortar el título) y el globo de la leyenda.
- Vender chatarra con un objeto gris o blanco que pida una misión que puedes tomar: no se vende.
