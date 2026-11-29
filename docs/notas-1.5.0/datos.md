# 1.5.0 — paquete 3: datos (Enciclopedia, Mazmorras, Builds sin el motor)

Build: `ALFA_DIST=dist15-datos` (la Enciclopedia se hizo aparte en `dist15-datos-enc`). Textos nuevos:
`textos/<loc>/Alfa_1.5.0-datos.json` (37 claves por idioma; el inglés en el `Textos.lua` de cada módulo).
Falta `tools/textos.py generar` (lo hace quien junta); `textos.py estado` no marca ninguna clave de estos módulos.

## Conteo de `sin_polestar.py` (por módulo)

| Módulo | Antes | Ahora |
|---|---:|---:|
| Alfa_Enciclopedia | 160 | **0** |
| Alfa_Mazmorras | 99 | **0** |
| Alfa_Builds | 41 | **0** |

`--contar` del repositorio entero: ninguna parte sube (todas bajan con lo de los demás paquetes). No se corrió `--aceptar`.

## Los datos: `tools/datos.py`, `src/Alfa_Datos`, `src/Alfa_Datos_Objetos` (nuevo)

`python -I tools/datos.py --sin-comparar` regenera los dos paquetes. **ESQUEMA 4** (y `ESQUEMA_OBJETOS 1`). Todo son números de VMaNGOS (manda) y CMaNGOS (llena); ningún texto de Blizzard.

- **Misiones** (campos 17-22): recompensas (objeto, cuántos), a elegir, dinero, reputación (facción, valor), xp de la base y el hechizo que enseña.
- **pnj_info** campo 8: el lado del PNJ por su plantilla de facción (`lado_de`: hostil solo a la Horda = Alianza, y al revés). Resuelve el pendiente de la 1.4.9 «agregar facción a pnj_info» (R43 de Rutas puede usarlo: `AD.Info(npc).lado`).
- **C22**: fuera de los continentes cada grupo de lugares lleva su altura (5.º número; `AD.Mundo` / `AD.Lugares` la traen como `z`).
- **`Alfa_Datos/Mazmorras.lua`** (nuevo, en el `.toc`): `mazmorras` (tipo, niveles de `instance_template`, jugadores, entradas de `areatrigger_teleport` + `areatrigger_template` en el mundo, jefes de `instance_dungeon_encounters` + `instance_encounters` con su orden, misiones por área de la instancia y por objetivos que solo están dentro), `pesca` (R31: `fishing_loot_template` por área + `skill_fishing_base_level`), `pools` (C21: `pool_creature` / `pool_gameobject`, con el pool madre de las vetas) y `obj_info` (cofre, hierba, mineral, banco de peces, de misión, buzón).
- **`src/Alfa_Datos_Objetos/`** (paquete nuevo, `LoadOnDemand`, ~1,9 MB): `catalogo` (los 17 718 objetos: clase, subclase, calidad, ranura, nivel, nivel de objeto, máscaras de clase y raza, oficio y rango, reputación, grupo montura/mascota/receta/tabardo, hechizo que enseña o invoca, misión que empieza, ligado, único, estadísticas **con los bonos de equipar** de los hechizos de cada pieza, armadura, daño, velocidad, precios), `fuentes` (de **todos** los objetos: los 15 PNJ más probables, cofres, comerciantes, misiones que lo dan y a elegir, contenedores, recetas, pesca y «botín del mundo» con su rango de niveles cuando lo sueltan más de 40 a menos del 1 %) y `recetas` (objeto, cuántos, oficio, rango para aprender, amarillo, gris, reactivos y el objeto que la enseña). Va aparte porque solo lo piden la Enciclopedia y la búsqueda de equipo de Builds.
- Licencias al lado (las copia `datos.py`), `tools/legal.py` con sus entradas (AVISOS y TERCEROS) y `--huellas` corrido.
- `tools/integridad.py`: misiones con 22 campos, «:» permitido (jefes y estadísticas) y un repaso nuevo del paquete del catálogo (`revisar_objetos`). Ahora: 0 problemas.
- `tools/prueba_datos.py`: 6 casos nuevos (lado, `_c`, alturas C22). 47 casos, 0 fallas.

## AlfaDatos (`src/Alfa_Nucleo/DatosPropios.lua`)

Lo nuevo (todo documentado en la cabecera del archivo):
- `AD.Mazmorra(mapa)` (tipo, min, max, jugadores, entradas `{ c, wx, wy, z, nivel, map, x, y }`, jefes `{ orden, encuentro, npc }`, misiones, áreas; más los jefes aprendidos), `AD.Mazmorras()`, `AD.MazmorraDeEncuentro(enc)`, `AD.MazmorraDeArea(area)`, **`AD.EntradaMazmorra(mapa)`** (el pendiente de la 1.4.9 para `D.Entrada`: ya lo usa).
- `AD.Pesca(area)` (R31), `AD.Pool(ref)` (C21), `AD.ObjetoMundoInfo(id)`, `AD.Visto(ref)` (C8, lo que anota `Aprende.lua`), `AD.Instructores(tipo, clase)`.
- Catálogo: `AD.CargarObjetos`, `AD.ObjetosListos`, `AD.MotivoObjetos` (solo el código), `AD.ActivarObjetos`, `AD.Objeto(id)`, `AD.CadaObjeto(fn)`, `AD.CuantosObjetos()`, `AD.FuentesDe(item)`, `AD.Receta(hechizo)`, `AD.STAT`, `AD.GRUPO`.
- `AD.Mision` gana `recompensas`, `elegir`, `dinero`, `rep`, `xp`, `hechizo`; `AD.Info(npc).lado`; `AD.EnMapa(c, wx, wy, piso)`; `AD.Lugares` escoge el piso con `AD.PisoDe(c, z, ui)` (lo pone Mazmorras, C22); `AD.OlvidarCache()`.
- **Nombres del juego**: `AD.Nombre(tipo, id)` con `"pnj"` (lo aprendido, o el globo de la criatura: `C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<id>-0000000000")`), `"hechizo"` (C_Spell), `"faccion"` (C_Reputation), `"mapa"`, `"area"` (C_Map), `"instancia"` (GetRealZoneText); `AD.PedirNombre(tipo, id)` (objetos y misiones con `RequestLoad…`; los PNJ en una cola de **8 por segundo** con 3 intentos, porque mirar el globo de uno que el juego no conoce es una pregunta al servidor), `AD.AlNombre(fn)` (con `ITEM_DATA_LOAD_RESULT` / `QUEST_DATA_LOAD_RESULT` por `N.Evento`), `AD.NombrePendiente`. Ningún paquete de nombres: lo de `Polestar_<idioma>` ya no se lee en estos módulos.
- Prueba: `tools/banco/prueba_150_datos_api.lua` (9 pasos).

## Mazmorras

| Antes (motor) | Ahora (propio) |
|---|---|
| `Dungeons.List/Get/Load/ForMap/Bosses/Meta`, `Codex.Instance` | `D.Lista/Info/Jefes/Listo/MazmorraActual` desde `AD.Mazmorra` + la tabla propia `D.CLAVES` (mapa de la instancia → la clave de siempre, para no perder progreso, entradas guardadas ni consejos). Nombre con `GetRealZoneText`; jefes con el nombre del juego (globo) o el aprendido por idioma; entrada la más cercana de las que trae (varias alas) |
| `Codex.Item` (botín, R41) | `D.BotinDe` con `AD.Botin`: de misión siempre; poco común o mejor con 5 % o más (épico siempre); lo de todos los días (consumibles, materiales) y lo gris no. Calidad del juego o del catálogo si ya está cargado; sin calidad todavía, no se guarda y se rehace |
| `Dungeons.Quests/Quest/QuestFor/ObjectiveText` | `D.Misiones/Mision/ParaQuien/Cerrada/TextoObjetivos` (bando de sus razas o, si no pide, el de quien la da) |
| `Dungeons.PickupPlan/PickUp/HandIn` (R42) | `P.PlanRecoger` + **planes de Alfa** (`AlfaPlanes.Recibir/Seguir`): ir a quien da, tomarla (o la primera previa que falta), por el camino más corto, y al final la entrada; «Entregar»: ir a quien recibe y entregar. Sin Mis planes, la flecha. Las grises ya no se recogen («Gris para ti») |
| `Dungeons.BestAt/QuestXP/Attunements/AttunementState/Attune/Find` | `D.MejorNivel/XPMisiones/Requisitos/EstadoRequisito/GuiarRequisito/Buscar` (requisitos y llaves escritos por Alfa con ids del juego: MC 7848, Onyxia 6502/6602, BWL 7761, sello 4743/12344, Naxxramas 9121-9123, Scholomance 5505/5511 + 13704, BRD 3802/11000, llaves de Stratholme, La Masacre, Escarlata, Gnomeregan, mazo de Zul'Farrak, cetro de Maraudon; verificados contra VMaNGOS) |
| `Dungeons.Art` | un pedazo del plano de la mazmorra del juego (`C_Map.GetMapArtLayerTextures` del plano de su primer jefe, guardado en `entradas[key].ui`); sin plano, el ícono |
| `UI.ClassToast` (DUNGEON_TOAST) | la tarjeta la decide Alfa al subir de nivel (`M.RevisarAbiertas`: la mazmorra cuyas misiones se te acaban de abrir, una vez por mazmorra y personaje, `dungeons.headsUp`) y sigue escuchando `DUNGEON_TOAST` |
| `Pins.SetLayer/ClearLayer` | `N.Pines.Capa/Limpiar` |
| `A.L["Discovery"]/["Dungeons"]` | la página por su clave (`key = "discovery"`) y la pestaña con `L["Mazmorras"]` (en los 10 idiomas igual al de la ventana) |

Mejoras:
- **R41**, **R42**: arriba.
- **O57**: los consejos van en `src/Alfa_Mazmorras_Consejos/` (paquete nuevo a pedido: `Consejos/*.lua` movidos con `git mv` + `Entregar.lua` → `AlfaMazmorras.RecibirConsejos`). Se cargan la primera vez que se piden los jefes, nunca al entrar ni en combate (los jefes no se guardan sin ellos). `tools/textos.py` los sigue leyendo (lee `Consejos/` de cada carpeta).
- **C22**: `D.AprenderPiso` (al cambiar de blanco dentro de una instancia, fuera de combate: un PNJ con un solo lugar en la instancia dice que su altura está en tu plano) → `mazmorras.pisos[mapa][plano] = { zMin, zMax }`; `AlfaDatos.PisoDe` lo usa para poner cada punto en su piso.
- **C48**: `Intentos.lua`, `Podio.lua` y `SalasManada.lua` con la hora del servidor (`D.Ahora` → `GetServerTime`); el límite de instancias y las vueltas ya la usaban.
- **C8**: `LOOT_OPENED` dentro de la mazmorra cuenta, una vez por cuerpo, el botín de cada jefe (`mazmorras.vistos[npc] = { k, [item] = veces }`); la celda del botín dice «visto por ti: 3 de 40».
- **Forever**: la entrada por donde entraste (`PLAYER_LEAVING_WORLD` → `PLAYER_ENTERING_WORLD`) y los jefes que venciste se aprenden (`mazmorras.aprendidas[key]`) para las mazmorras que las bases no traen (y para cualquier encuentro que falte).
- `AlfaMazmorras.Clave(mapa)` (lo pidió la Enciclopedia), `AlfaMazmorras.RecibirConsejos`, y para los paquetes 6 y de la ventana: **`AlfaMazmorras.Lista()`** → `{ { key, nombre, zona, min, max, tipo, jefes }, ... }` (por nivel, desde los datos propios; sin ellos, en combate, lo guardado en la cuenta) y **`AlfaMazmorras.Entregar(key)`** → true | false (el plan de Alfa a quien recibe cada misión de esa mazmorra; si no hay nada, un aviso dice por qué).
- La revisión al llegar a la entrada muestra hasta 5 cosas (con las misiones de los datos propios, lo de antes de un jefe quedaba fuera).

Pruebas: nueva `prueba_150_datos_mazmorras.lua` (11 pasos; quita `Alfa.Dungeons/Codex/Pins/Lookup/ItemDB` mientras corre). Puente 1.5.0 en `prueba_148_d_mazmorras` (U26: cuenta los planes de Alfa en vez de `Dungeons.PickUp`) y `prueba_149_d_mazmorras` (el juego simulado pasa puntos a mapas, nombra la instancia y a quien recibe).

## Builds

- `Equipo.lua`: la búsqueda del equipo meta recorre `AD.CadaObjeto` (el catálogo de Alfa) con `AD.Objeto` (las estadísticas traen los bonos de equipar) y solo lo que tiene fuente (`AD.FuentesDe`), sin `Codex`/`ItemDB`; los nombres del juego («Objeto n.º 1234» solo mientras llega, y se repinta); «De dónde sale» = `AlfaEnciclopedia.Subtitulo`; «Cómo conseguirlo» = `AlfaEnciclopedia.Guiar` (nuevo, el mismo «Guíame» de la ficha).
- `Avisos.lua`: el instructor de tu clase más cercano de tu bando y continente (`AD.Instructores` + `AD.Info(npc).lado` + `AD.Lugares`), con «Llévame» por `N.Viaje` (sin `Engine.TrainingAdvice`); el premio de una misión de clase con nombres del juego (`M.NombrePremio`, sin `UI.ClassCard`; `m.nombreRecompensa` de respaldo); quien la da con `AD.Nombre` (sin `Names.Npc`).
- `Pagina.lua`: desplazar la ventana sin `Widgets.ScrollTo` (usa `N.Ventana.Desplazar` si la ventana lo trae; si no, `SetVerticalScroll` dentro del rango y el `OnVerticalScroll`/`OnSizeChanged` del marco).
- **O74**: cada `Builds/<Clase>.lua` trae su tabla dentro de una función (`M.Clase("MAGE", function() return {…} end)`): al entrar solo se arma la de tu clase; las otras, si se piden (`M.DatosClase(token)`); si el juego aún no dice tu clase al cargar, se arma la primera vez que se pide.
- El texto «Eso no es una cadena de build de Alfa. Empieza con ALFA1;» pasó a «Esa cadena no es un build de Alfa: empieza con ALFA1;» (`renombrar_texto.py`: el conteo lo leía como `Alfa.Empieza`).

Prueba: nueva `prueba_150_datos_builds.lua` (7 pasos).

## Enciclopedia (hecha por un ayudante del paquete, `dist15-datos-enc`)

| Antes (motor) | Ahora (propio) | Dónde |
|---|---|---|
| `Codex.Item/Npc/Object/Quest/Spell/Faction/Instance/Zone/FollowUps/WithRole/Each/Index/Meta/Name` | `M.Base`: registros con la misma forma desde AlfaDatos (`AD.Objeto` + `AD.FuentesDe`, `AD.Pnj`/`AD.Info`, `AD.ObjetoMundo`/`AD.ObjetoMundoInfo`, `AD.Mision`, `AD.Siguientes`, `AD.Mazmorra`) | `Datos.lua` (nuevo) |
| `M.Codex()` / `M.CodexListo()` | `M.Datos()` / `M.DatosListos()` (carga `Alfa_Datos` y, al abrir, `Alfa_Datos_Objetos`; nunca en combate) | `Base.lua` |
| `Lookup.Sources/BestSource/Nearest/PlayerInfo/SideOK/QuestSide/QuestBlock/QuestFor/ProfessionName/Subtitle` | `M.Lk.*` propio (lo que puedes primero, luego el viaje en línea recta a 7 yd/s, luego el %) | `Datos.lua` |
| `Levels.Share/MAX_LEVEL`, `Rares.History/Key` | `M.Lk.Share`, `GetMaxPlayerLevel`; `AlfaDB.rares.history[reino]` solo leído | `Datos.lua`, `Fichas.lua` |
| `Search.Fold/LocalName`, índice en inglés del Codex | pliegue propio y **el nombre del juego en tu idioma** (`Nombres.lua` pide lo que falta) | `Catalogo.lua`, `Nombres.lua` |
| `ItemDB.Get`, `QoL.Riding` | catálogo de Alfa; equitación por tu habilidad (el costo de entrenar no está en los datos) | `Catalogo.lua`, `Fichas.lua`, `Coleccion.lua` |
| `Pins.*`, `UI.Lookup.OpenGuide`, `Engine` (pestañas), `Guides`, `Lookup.Guide/CuratedGuide` | `N.Pines`; «Guíame» propio: Recolección, `AlfaRuta.LlevameMision`, la flecha a la fuente; guías con `AlfaGuia` (paquete 1) si existe | `Ventana.lua`, `Fichas.lua`, `Pagina.lua` |
| `Lookup.OnItemClick` (Alt+clic) | `N.ClicObjeto("Alfa_Enciclopedia")` | `Pagina.lua` |

- Nombres: lo que la caché del juego ya sabe entra al armar; lo demás se pide (40 objetos o misiones por segundo, 8 PNJ nuevos por segundo, nada en combate); el catálogo se reordena cada 15 s mientras llegan, sin perder la fila ni la ficha. Mientras: «Objeto n.º 1234», «Misión n.º 1234», «Cargando nombre…» y luego «PNJ n.º 1234»; un objeto del mundo dice lo que es (Cofre, Hierba, Veta de mineral, Banco de peces…).
- **R60** (`Blanco.lua`, nuevo): en el globo de un PNJ, «Tiene N misiones para ti» y «Vende N cosas · suelta X (20 %)», solo con lo ya cargado, fuera de combate, sin secretos. Ajuste nuevo **`enciclopedia.fichaBlanco`** (sí): ruta nueva de fábrica, sin migración (**`fabrica.py --aceptar` al juntar**).
- **C8**: «visto por ti: 3 de 40» (`AD.Visto`) en quién lo suelta, cofres, «Suelta» y «Lo que da».
- **C21**: «Sale uno de estos» e insignia «Uno de varios» (`AD.Pool`).
- **R31** (lado Enciclopedia): «Se pesca» con el nivel de Pesca y la etiqueta «Pesca» en Origen.
- **O73, en parte**: nada de la Enciclopedia carga ni trabaja al entrar (el paso 1 de su prueba lo revisa) y el catálogo de 2 MB solo al abrirla, nunca en combate. **No se partió** en un paquete a pedido: la página, los comandos, la API, el Legado y 40+ pruebas leen el módulo al entrar; partirlo pide carpeta y `.toc` nuevos y la lista del instalador (decisión del coordinador).
- `AlfaEnciclopedia.Subtitulo(tipo, id)` y `AlfaEnciclopedia.Guiar(tipo, id, dueno)` nuevos.
- Prueba: `prueba_150_datos_enciclopedia.lua` (11 pasos; quita `Codex/Lookup/ItemDB/Search/Engine/Guides/Levels/Rares/QoL/Pins`). Puente 1.5.0 en `prueba_138_enciclopedia`, `prueba_137e_planes` (paso 6: «Guíame» pone la flecha), `prueba_137_mundo` (`AlfaGuia.Lista` simulada), `prueba_139_modulos` (pasos 90/91: el nombre del juego).

## Pruebas (resumen)

Verde con `dist15-datos`: `prueba_150_datos_api` (9), `prueba_150_datos_mazmorras` (11), `prueba_150_datos_builds` (7), `prueba_150_datos_enciclopedia` (11), y las viejas `146_mapa_botin`, `146_podio`, `147_mazmorras_combate`, `148_d_equipo`, `148_d_mazmorras`, `149_d_mazmorras`, `137b/138_enciclopedia`, `137e_planes`, `137_mundo`, `139_modulos`, `142/143_combate`, `137_oficios`, `146/147_datos*`, `147_aprende`; `prueba_botones` con `BANCO_PAGINAS=mazmorras,builds,enciclopedia`: 216 botones, 0 errores (23 «sin efecto» a revisar, casi todos pestañas vacías del banco sin nombres del juego). `revisar.py` sin errores, `humo.py` 0 errores, `integridad.py` 0, `prueba_datos.py` 47/0, `legal.py`: solo quedan 9 de otros paquetes (GatherLite, OpenMap, TerrainWorldMap, CREDITOS.md).

**`falla_antes.py`:** la de la Enciclopedia falló con HEAD de verdad (25 líneas). Las mías salen «falla con HEAD» solo por **corte a los 300 s**, y una de control que pasa con HEAD (`prueba_146_podio`) también se corta: hoy el build de HEAD con el banco de ahora no termina (no es prueba). Por construcción fallan con HEAD (llaman `AD.Mazmorra`, `AD.CargarObjetos`, `AD.Pesca`, `M.ClasesArmadas`, `AlfaMazmorras.Lista/Entregar`, que HEAD no tiene, y quitan `Alfa.Dungeons/Codex/ItemDB`); repetir `falla_antes.py` al juntar.

## Lo que queda sin reemplazo propio (y por qué)

- **Costo de entrenar equitación** (Enciclopedia, «Mi primera montura»): los datos no traen lo que cobra cada instructor. `npc_trainer.spellcost` en `datos.py` lo daría (no se hizo: nadie más lo pedía en esta versión).
- **Guías cuidadas y abrir una guía en pestaña** (Enciclopedia, `F.GuiaDeZona`/`F.AbrirGuia`): dependen de `AlfaGuia` (paquete 1: `Lista`, `AbrirPestana`/`Abrir`). Sin ella, «Guíame» va con la flecha y no se ofrece la guía de la zona.
- **`SPELL_CARDS` / `CLASS_CARD`** (Builds/Avisos.lua) siguen siendo pedidos que manda el motor de guías (paquete 1): el texto y «Llévame» ya son propios; quién decide cuándo, no.
- **`DUNGEON_TOAST`** del motor (`motor/Alfa/UI/DungeonToast.lua`, no es de este paquete) puede seguir mandándola: se anota y no se repite.
- La profesión de cada instructor de oficio no está en los datos (el filtro dice «Instructores»).
- Las mazmorras propias de Forever (Ciudad de Dalaran, Excavación de los Humedales, Ruinas de Lordaeron, Sala de los Thanes) no están en las bases: sus niveles y entrada salen de lo guardado en la cuenta (de versiones anteriores) y de lo que se aprende al jugarlas; sus jefes, de lo que se vence.

## Para el coordinador

- Carpetas nuevas: `src/Alfa_Datos_Objetos/` (LoadOnDemand, depende de Alfa_Nucleo) y `src/Alfa_Mazmorras_Consejos/` (LoadOnDemand, depende de Alfa_Nucleo y Alfa_Mazmorras). `build.py` las copia solas; **`tools/empaquetar.py`** (lista `DATOS_ARCHIVOS`: falta `Mazmorras.lua`; y las dos carpetas nuevas) y el **instalador** (las carpetas que viajan) deben conocerlas.
- `tools/legal.py`: entradas nuevas para `Alfa_Datos_Objetos` (AVISOS y TERCEROS) y `--huellas` corrido (también anotó lo que otros paquetes quitaron: OpenMap, TerrainWorldMap, GatherLite; sus TERCEROS/CRÉDITOS siguen siendo de ellos).
- `fabrica.py --aceptar` por `enciclopedia.fichaBlanco`.
- `Alfa_Builds/LICENSE-Polestar.txt` y su línea de `legal.py` («lo de Polestar en Talentos»): Builds ya no usa nada del motor; revisar si queda algo derivado antes de quitarlo.
- Para Rutas (R43): `AD.Info(npc).lado` ya trae el bando de cada PNJ.
- Para Pesca («Aquí pescas», R31): `AD.Pesca(area)` → `{ nivel, objetos = { { id, pct } } }`.

## Para revisar en el juego

1. Que el globo de una criatura que nunca viste dé su nombre (`C_TooltipInfo.GetHyperlink("unit:Creature-…")`) y que pedir nombres no traiga desconexiones ni tirones; en ruso y coreano.
2. Mazmorras: la lista con sus nombres en tu idioma, «Llévame a la entrada» en una con varias alas (Monasterio Escarlata, La Masacre), el arte (el pedazo del plano), los jefes con su nombre y su botín (VanCleef: la armadura sí, la tela no).
3. «Prepárame» en las Minas con nivel 17-18: el plan en Mis planes, la flecha a quien da cada misión y al final a la entrada; «Entregar» al salir.
4. Entrar a una mazmorra de Forever: la entrada aprendida y los jefes que vas venciendo.
5. Dentro de una mazmorra de varios pisos (Gnomeregan, Profundidades de Roca Negra): apuntar a un jefe y que su punto quede en su piso.
6. Builds: «Buscar equipo» sin tirones, los nombres que llegan, «Cómo conseguirlo»; el aviso de hechizos nuevos con el instructor más cercano de tu bando.
7. La Enciclopedia: ver la lista de la sección de arriba.
