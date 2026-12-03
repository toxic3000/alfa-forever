# 1.5.8 — Análisis: guardado (¿Alfa olvida lo que aprende?)

Área «guardado». Build: `dist158-guardado`. Scripts: `docs/notas-1.5.8/guardado/` (`sv_comparar.py`,
`sv_revisar.py`, `run_fiel.py`, `fiel.py`). Escenas: `tools/banco/analisis158_guardado_*.lua` (el guardián vive en
`analisis158_guardado_guardian.lua`). Del WTF real solo se leyó; las copias para medir quedaron en una carpeta
temporal, fuera del repositorio.

## Resumen

1. **Falsa alarma: guardar funciona.** Entre el 01/12 22:08:51 y el 02/12 20:16:05 **el juego no se abrió ni una
   vez**. Lo confirman el registro del lanzador de Battle.net, las fechas de `Blizzard_GlueSavedVariables.lua` y el
   /played del servidor, que solo creció 12 s más de lo que Alfa había anotado. Las 1.5.5, 1.5.6 y 1.5.7 se
   instalaron con el juego cerrado y nadie entró con ellas, así que no había nada que guardar. Cada salida desde el
   29/11 escribió los archivos, y el /reload de las 20:57:32 de hoy escribió los cinco de Alfa.
2. **Los `Alfa.lua` encogieron a propósito.** La migración 11 (1.5.6, los «datos muertos» del motor anterior)
   movió 33 KB de la cuenta y 45 KB del personaje a `AlfaRespaldosDB.limpieza`. Son 78 KB que vuelven con
   `/alfa limpieza volver` hasta el 16/12. No se perdió nada de lo que el Alfa de hoy lee.
3. **Lo que se guarda está sano.** Los archivos que el juego escribió hoy cargan limpios: 0 valores raros y 7,6 %
   del tope de constantes de Lua 5.1. En el banco, 11 escenas largas (con hasta ~57 000 respuestas del juego en
   secreto y eventos con datos secretos), 6 cuentas viejas y la cuenta real no dejan nada que el juego no pueda
   guardar. Salir cuesta ~20 ms con los 1,3 MB reales. Cargando las variables guardadas como lo hace el juego, el
   resultado es idéntico.
4. **Lo que falta es para la próxima vez.** El banco carga las variables guardadas en otro orden que el juego, su
   volcado tira en silencio lo que no se puede guardar, no hay guardián y Alfa no sabe decir si su última sesión se
   guardó. La respuesta de hoy hubo que sacarla a mano de los registros de Windows y de Battle.net.
5. **Propuesta:** un testigo de guardado con el /played (probado con los datos reales: diría «se guardó bien, 12 s
   de diferencia»), un guardián compartido entre el banco y `/alfa confirmar`, y el banco cargando las variables
   guardadas como el juego.

## La línea de tiempo (evidencia)

Horas locales (UTC−6). Lanzador: `%LOCALAPPDATA%\Battle.net\Logs\battle.net-*.log` (líneas
`LaunchBinary: uid=wowf` y `TrackingInfo(uid=wowf ... running=0)`, en UTC). Escrituras: fechas de los archivos y de
sus `.bak` en `WTF\Account\389859538#1\...`. Instalaciones: zips de `respaldos\WTF-*.zip` (los hace `instalar.py`
antes de instalar, con las fechas originales adentro).

| Qué pasó | Abrió el juego | Se cerró (lanzador) | Alfa escribió | Versión en juego |
|---|---|---|---|---|
| sesión | 30/11 21:10:28 | 21:26:44 | 30/11 21:26:16 | 1.5.0 local (inst. 30/11 20:05) |
| sesión | 01/12 01:46:07 | 01:49:36 | 01/12 01:49:20 | 1.5.0 local con Senderos (inst. 00:56) |
| instalaciones 1.5.1–1.5.4 | — | — | — (11:24, 14:28, 15:35, 17:38: `AddOns.txt`) | |
| sesión | 01/12 21:43:16 | 22:08:51 | **01/12 22:08:36** | 1.5.4 (inst. 17:38) |
| instalaciones 1.5.5, 1.5.6, 1.5.7 | **ninguna sesión** | — | — (02/12 00:16, 14:52, 19:10) | |
| sesión de hoy | 02/12 20:16:05 | (sigue abierto) | 20:20:57 (al entrar al mundo, solo lo de la pantalla de personajes) y **20:57:32 /reload: todo** | 1.5.7 |

- El lanzador del 02/12 corrió de 09:01 a 20:08 sin un solo `uid=wowf running=1`. Entre 01:04 y 09:01 no estuvo
  abierto, y Forever entra con `-launcherlogin`.
- `Blizzard_GlueSavedVariables.lua` se escribe al pasar de la pantalla de personajes al mundo (hoy: 20:20:57). Su
  `.bak` era del 01/12 22:08:37 cuando se volvió a escribir hoy, así que en medio nadie entró al mundo.
- Los tres `Blizzard_*.lua` de la cuenta que el coordinador vio a las 20:20 son de esa misma pantalla de personajes.
  Los del mundo (`Blizzard_CombatLog`, los del personaje, `chat-cache.txt`, `layout-local.txt`) se escriben al
  salir o con /reload, y todos quedaron a las 20:57:32.
- **El /played del servidor lo confirma desde adentro.** El `.bak` del personaje tiene
  `AlfaNucleoCharDB.inicio.jugado.total = 676487` (medido en `en = 1796183049`) y la última sesión termina en
  `fin = 1796184516`, así que lo esperado era 676487 + 1467 = 677954 s. Hoy, al entrar, el servidor dijo
  `677966`: 12 s de diferencia, que es la pantalla de carga. Si hubiera habido una sesión sin guardar, la
  diferencia sería de minutos u horas.
- No hubo caídas: `_forever_\Errors` está vacío desde el 11/11 y el registro de aplicaciones de Windows no tiene
  ningún evento de `Wow.exe` desde el 28/11. Tampoco hay VirtualStore ni permisos raros (`icacls`: Usuarios (F);
  `attrib`: solo A).
- `instalar.py` solo hace el zip de WTF, pasa `Polestar.lua` a `Alfa.lua` si falta y cambia `AddOns.txt` (por eso
  `AddOns.txt` tiene 19:10:32). El instalador `.exe` solo toca `Alfa_Nucleo.lua` para marcar `enviado = true` en el
  buzón, con respaldo `.antes-del-buzon` (no existe: nunca lo tocó).
- La carga también funciona: en el archivo de hoy siguen idénticos `comercio.reinos` (533 513 B), `lya.historias`,
  `mapas` y `rares.history`, y `alfaMigraciones` pasó de 9 a 13. El error del beta de Forever («guarda al salir pero
  no carga al entrar», descrito por los autores de ForeverSVBridge y Forever Data Protect en CurseForge) no está
  pasando en la 1.60.1.

Para los demás analistas: **las 1.5.5 y 1.5.6 nunca corrieron en el juego.** Lo que se sabe del juego real de la
1.5.x es la sesión de la 1.5.4 (01/12) y la de la 1.5.7 de hoy, cuyos archivos ya están escritos (20:57:32).

## Por qué encogieron los archivos (antes 01/12 22:08 → ahora 02/12 20:57)

`python -I docs/notas-1.5.8/guardado/sv_comparar.py VIEJO NUEVO` (solo nombres de ramas y tamaños, sin valores):

| Archivo | Antes → ahora | Qué se fue | A dónde |
|---|---|---|---|
| cuenta `Alfa.lua` | 36 469 → 12 148 B | `names` 26,9 KB, `update.probed` 4,6 KB (144 nombres de otros jugadores), `gearScales`, `transit`, `instances` | `AlfaRespaldosDB.limpieza.cuenta` (33 420 B), por la migración 11 (`src/Alfa_Comodidades/Limpieza.lua:165`) |
| personaje `Alfa.lua` | 48 503 → 17 361 B | `stepKeys` 30,7 KB, `shapes`, `ownShapes`, `shapeVersions`, `closedTabs`, `instanceRuns`, `gone`, `dungeonPickup`… (las 19 claves de `Li.PERSONAJE`) | `AlfaRespaldosDB.limpieza.pj` (45 031 B) |
| cuenta `Alfa_Nucleo.lua` | 1 057 253 → 1 096 025 B | `bolsas.personajes["Toxic-"]` y `comercio.recetas["Toxic-?"]`, los registros sin reino que la 1.5.6 junta con el del reino (`Alfa_Bolsas/Datos.lua:94`, `Alfa_Comercio/Precios.lua:602`); 28 de 35 entradas de `bienvenida.usados` (migración 10, `Alfa_Mundo/Capas.lua:803`) | crece por `AlfaRespaldosDB.limpieza` (+78 KB), `medidas` y `aprende` |
| ajustes | — | `recoleccion.{hierbas,mineria,pesca,tesoros} = false` → de fábrica | migración 10 (`Capas.Reparar156`): el modo limpio ya los esconde con `suprimidas`. Es reparación a propósito |

Toda la merma tiene dueño y respaldo. El respaldo de la limpieza se borra solo el 16/12 (`Li.DIAS = 14`), y los zips
de `respaldos\` guardan el estado completo de antes de cada instalación (`WTF-20261202-191031.zip` = el 01/12 22:08).

## Lo que Alfa escribe: ¿algo que el juego no pueda guardar?

Variables guardadas: `AlfaDB`/`AlfaCharDB` (`motor/Alfa/Alfa.toc:11-12`), `AlfaIdiomaDB`
(`src/Alfa_Idioma/Alfa_Idioma.toc:7`) y `AlfaNucleoDB`, `AlfaRespaldosDB`/`AlfaNucleoCharDB`
(`src/Alfa_Nucleo/Alfa_Nucleo.toc:8-9`). Ningún otro módulo declara las suyas: todo pasa por
`N.Datos`/`N.DatosPersonaje` (`src/Alfa_Nucleo/Nucleo.lua:444,497`). Por eso no existe un `Alfa_Mazmorras.lua`, y es
lo correcto.

**En el juego real** (`sv_revisar.py` sobre los archivos de las 20:57:32): todos cargan. Hay 19 801 constantes
únicas (7,6 % del tope de 262 143 de una función de Lua 5.1), profundidad máxima 10, sin NaN, sin infinitos, sin
bytes de control y sin claves raras. Compilar los cuatro cuesta ~20 ms en Lua 5.1.

**En el banco** (`analisis158_guardado_guardian.lua` al final de cada escena, después de PLAYER_LOGOUT): recorre
cada variable de los `.toc` cargados y busca valor secreto (userdata del banco), función, userdata, tabla con
metatabla, ciclo, tabla compartida, clave que no sea texto ni número, NaN/infinito y cadena de más de 20 000
letras.

| Escena (dist158-guardado) | Secretos que salieron | Problemas |
|---|---|---|
| `prueba_140_dia` (7 días) con `BANCO_SECRETOS=azar`, y con `BANCO_PELEA=azar` | lo de la escena | 2 tablas compartidas |
| `_todo_dia`, `_todo_dia2`: el día con **toda** la lista de `prueba_140_secretos` + `UnitPosition`, `GetPlayerFacing` | 49 970 y 57 055 | 2 tablas compartidas |
| `serie150_secretos` (mazmorra, semillas 150 y 7) | 1 629 | 2 tablas compartidas |
| `prueba_157_mazmorras` (la vuelta), `prueba_157_integracion`, `serie150_viaje`, `prueba_140_secretos` | — | 0–6 tablas compartidas |
| `_eventos`: ENCOUNTER_*, BOSS_KILL, CHAT_MSG_* (grupo, susurro, hermandad, PNJ, botín, sistema), PARTY_INVITE_REQUEST **con sus datos en secreto** | todos | 0, y 0 errores de Lua |
| `_salida` con la cuenta real (1,3 MB) y con las 6 cuentas viejas de `tools/banco/cuentas/` | — | 0 en la real; 1 tabla compartida en las viejas |

Con los mismos eventos en claro, `AlfaNucleoCharDB.mazmorras` guarda 807 B; con los datos secretos, nada. O sea, los
guardianes (`Fa.AlEmpezar` `Alfa_Mazmorras/Aprender.lua:244`, `M.Legible` `Alfa_Combate/Resumen.lua:636`, `N.LeerNumero`) tiran lo secreto
antes de guardarlo. **Nada no serializable llega a las variables guardadas.**

Las tablas compartidas (el juego las escribe dos veces y al volver son dos tablas distintas) no hacen daño porque
nadie compara por identidad:

- `AlfaCharDB.alfaViaje.sigue.legs[i]`: `from`/`desde` y `to`/`hasta` son la misma tabla
  (`motor/Alfa/Viaje/Seguir.lua:212`, guardada tal cual en `guardar()` `:298`). Después del /reload son copias y
  nadie las modifica (no hay `leg.from.x =`).
- `AlfaNucleoCharDB.lya.diaAyer` = `lya.dias[1]` (`src/Alfa_Lya/Dia.lua:45`). `ayer.dicho` queda solo en una, pero
  no se compara.

## Al salir: ¿algo que truene o tarde?

Hay unos 30 oyentes de PLAYER_LOGOUT/PLAYER_LEAVING_WORLD (Respaldos, Sesión, Bolsas, Lya, Medidas, Pesca, Recolección,
Ficha, Nivel…). Todos corren protegidos (`motor/Alfa/Base/Eventos.lua:97`, `LlamarProtegido`): un error no deja a
los demás sin su turno, y de todas formas el juego escribe aunque haya errores de Lua. Con la cuenta real cargada
(`analisis158_guardado_salida.lua`, 42 000 valores): PLAYER_LOGOUT 17–25 ms, y `N.RespaldarDatos(true)` (copiar lo
valioso, 155 KB) 23 ms. Ningún oyente tarda ni falla.

## Causas raíz (ordenadas por cuánto pesan en lo que vio Toxic)

1. **No hubo sesiones, no un fallo al guardar.** La premisa «salió del juego varias veces» no se sostiene: el juego
   estuvo cerrado de las 22:08 del 01/12 a las 20:16 del 02/12. El banco no podía decirlo, y Alfa tampoco: no tiene
   un testigo que distinga «no jugaste» de «jugaste y no se guardó».
2. **La merma de los `Alfa.lua` es la migración 11** (y un poco la 10), con respaldo. Se ve como pérdida porque nadie
   le dijo a Toxic, al ver los archivos, que había una limpieza. `/alfa limpieza` lo dice, pero solo si se pregunta.
3. **El banco ve el guardado distinto que el juego.** No es la causa de nada hoy, pero puede esconder la de mañana:
   - `tools/banco/run.py:134-136` carga `BANCO_GUARDADAS` **antes** de todos los addons. Su comentario dice «como
     hace el juego», pero el juego corre los archivos del addon, **después** pone sus variables y luego manda
     ADDON_LOADED (warcraft.wiki.gg, «Saving variables between game sessions»). Un módulo que tome una tabla
     guardada mientras carga escribiría en el juego en una tabla huérfana, y eso el banco no lo ve. Hoy se comprobó
     con `docs/notas-1.5.8/guardado/fiel.py`: `prueba_140_dia` dos veces, primero con el banco de siempre y luego
     cargando como el juego (`run_fiel.py`). El archivo guardado sale **idéntico** (0 hojas distintas, 0 de ruido).
     El único acceso antes de tiempo es una lectura: `motor/Alfa/Nav/Arrow.lua:577` (`Arrow.PL.poner()` lee
     `nav.placasPos` → crea la `AlfaDB` provisional de `Base/Ajustes.lua:58`). `Arrow:OnSettings` (`:3080`) la vuelve
     a aplicar, y `B.EsLaHecha` ya cuida que esa tabla no se confunda con la cuenta.
   - El volcado del banco (`run.py:177-201`) escribe `nil` en silencio para funciones, userdata y ciclos. Un secreto
     que llegara a una variable guardada pasaría todas las pruebas.
4. **No hay guardián.** Nada falla si mañana un módulo guarda un nombre secreto, un marco o una tabla de 5 MB.
   `Diagnostico.lua:405` mide el peso, pero deja fuera `AlfaRespaldosDB` (245 KB hoy).

## Propuesta

### A. El testigo de guardado (Núcleo + Inicio): que Alfa sepa si su última sesión se guardó

- **Dónde:** `src/Alfa_Inicio/Jugado.lua` ya pide el /played al entrar (`J.Pedir`, callando el chat) y guarda
  `jugado = { total, en }`, y `Inicio/Sesion.lua` anota `fin` de cada sesión al salir. Con eso basta, sin nada nuevo
  que guardar:
  - Al cargar (ADDON_LOADED de Alfa_Inicio, antes de que algo lo pise): `previo = { total = jugado.total,
    en = jugado.en, fin = sesiones[#sesiones].fin }`, y se calcula `esperado = total + (fin − en)`.
  - En TIME_PLAYED_MSG: `hueco = total_del_servidor − esperado`.
    - Si el hueco va de −60 a +120 s: «tu última salida se guardó bien».
    - Si es de +120 s o más: «Alfa no vio N min de juego de este personaje: el juego se cerró sin guardar (se cayó,
      se cerró a la fuerza, se apagó la PC) o jugaste sin Alfa».
    - Si es de −60 s o menos: «lo guardado viene de otra parte (un respaldo o otra PC)».
- **Dónde se ve:** solo cuando algo falla. Entonces va un `N.Suceso` y una línea en `/alfa errores`
  (`AlfaNucleoDB.errores.guardado`). Siempre hay un punto `nucleo.guardado` en `/alfa confirmar` (`N.Confirmar`,
  `Alfa_Nucleo/Confirmar.lua`) con la fecha de la última salida guardada y el hueco. Se expone
  `N.UltimoGuardado() -> { bien, hueco, fin }`.
- **Probado con datos reales:** con el `.bak` (01/12) y el archivo de hoy da hueco = 12 s, o sea «bien».
- **Cómo se prueba en el juego:** juega 3 min y sal normal: al entrar, `/alfa confirmar` dice «se guardó bien». Juega
  3 min y cierra `Wow.exe` desde el Administrador de tareas: al entrar dice «no vio ~3 min». Esto último el banco no
  lo puede ver; por eso es un punto de `/alfa confirmar`.
- **Banco:** una escena de 3 fases con `BANCO_GUARDADAS`. Fase 1 normal. Fase 2 «sin guardar»: la escena no deja
  escribir y simula /played +200 s. Fase 3 entra y el testigo debe decir «no vio ~3 min». Debe fallar con el código
  de hoy (`tools/falla_antes.py`).

### B. Un solo guardián: banco, `/alfa confirmar` y (opcional) al salir

- `src/Alfa_Nucleo/Guardado.lua`: `N.RevisarGuardado(opciones) -> { problemas = { {tipo, ruta}… }, pesos = {
  [rama] = bytes }, total }`. Es el recorrido de `analisis158_guardado_guardian.lua` (secretos con `issecretvalue`,
  función/userdata/hilo, metatabla, ciclo, compartida, clave rara, NaN/inf, cadena enorme) con tope de nodos y
  tiempo (`N.Tarea` si se usa en el juego).
- **Banco:** `tools/banco/comun.lua` gana `REVISA_GUARDADO()`, que llama a `N.RevisarGuardado` y falla con cualquier
  problema que no sea «compartida». Se pone al final de `prueba_140_dia`, `serie150_secretos`,
  `prueba_157_mazmorras` y `prueba_149_cuentas`. Además, el volcado de `run.py` imprime
  `GUARDADO NO SERIALIZABLE <ruta>` (y cuenta como ERROR) en vez de escribir `nil` callado.
- **`/alfa confirmar` / Diagnóstico:** «Lo que Alfa guarda está sano: N valores, X KB», o la lista de rutas con
  problema. `Diagnostico.lua:408` suma también `AlfaRespaldosDB`.
- **Limpiar al guardar (red de seguridad, opcional):** el último paso del reparto de PLAYER_LOGOUT
  (`Base/Eventos.lua`, al terminar la lista) quita lo no serializable de las tablas de Alfa y anota las rutas en
  `/alfa errores`. Cuesta ~20 ms con la cuenta real. Hoy no quitaría nada; vale por si una versión futura se
  equivoca, sin que el juego tenga que decidir qué hacer con un secreto.
- Las dos tablas compartidas: guardar `legs` solo con `from/to` y rehacer `desde/hasta` en `recuperar()`
  (Seguir.lua), y `lya.diaAyer` como copia o como índice. Así el guardián puede ser estricto.

### C. El banco carga las variables guardadas como el juego

- `run.py`: con `BANCO_GUARDADAS`, se leen aparte y cada addon recibe **sus** variables después de sus archivos y
  antes de ADDON_LOADED. Es lo que hace `docs/notas-1.5.8/guardado/run_fiel.py`, que se puede llevar tal cual. Si
  una variable guardada ya existía como tabla al terminar los archivos de su addon, se imprime con quién la creó
  (traza). Una nueva («nace mientras cargan») que no esté en una lista aceptada (hoy: `Arrow.lua:577`, solo lectura)
  es FALLA.
- Además, Alfa_Idioma va antes que Alfa en `MODULOS` (en el juego carga antes por `OptionalDeps`).
- `fiel.py` (diferencial: banco de siempre contra banco fiel, misma escena, mismas guardadas) entra en
  `prueba.py`: falla si hay hojas distintas.

## Lo que está bien

- Guardar y cargar funcionan en la 1.60.1. Toda salida desde el 29/11 escribió, y la carga trajo todo.
- Los guardianes de secretos (`N.Leer`, `N.LeerNumero`, `M.Legible`, `secreto()`) cumplen: ni con todo en secreto
  llega nada a lo guardado.
- Las migraciones 10–13 hicieron lo que dicen y con respaldo (`/alfa limpieza volver`).
- La salida es barata (~20 ms) y los oyentes están protegidos.
- R9 (la huella de `Respaldos.lua`) ya detecta un `AlfaNucleoDB` que llega vacío, y `Ajustes.lua` ya prevé la
  `AlfaDB` provisional (`B.EsLaHecha`).
- `instalar.py` se niega con el juego abierto y respalda WTF entero antes de cada instalación. Gracias a esos zips se
  pudo reconstruir esta línea de tiempo.

## Para repartir

- **Núcleo/Inicio:** el testigo de guardado (A) y `N.RevisarGuardado` + punto de `/alfa confirmar` (B).
  `Diagnostico.lua` debe contar `AlfaRespaldosDB`.
- **Banco/herramientas:** `REVISA_GUARDADO()` en las escenas largas, el volcado estricto y las variables guardadas
  como el juego en `run.py` (C), con `fiel.py` en `prueba.py`. Se puede partir de los archivos de
  `docs/notas-1.5.8/guardado/` y `tools/banco/analisis158_guardado_*.lua`.
- **Navegación (menor):** `alfaViaje.sigue.legs` guarda cada punto dos veces (`from`/`desde`, `to`/`hasta`).
- **Lya (menor):** `lya.diaAyer` es la misma tabla que `lya.dias[1]`. Además, `AlfaRespaldosDB.datos` copia
  `lya.historias` entera (139 KB, el 13 % del archivo de la cuenta) en cada respaldo de lo valioso.
- **Rendimiento/memoria (dato real del juego, no del banco):** la primera entrada de `AlfaNucleoDB.medidas` (1.5.7,
  02/12 20:21) dice `carga = 4022 ms`, `arranque = 66 ms` y memoria de Alfa 54 MB a los 30 s y **101 MB al salir**.
  El motor `Alfa` pasó de 6,4 a 38,3 MB en 36 min. Las variables guardadas aportan solo ~20 ms de lectura a esa
  carga.
- **Coordinación:** avisar a las demás áreas que los `Alfa*.lua` del WTF ya son de la 1.5.7 (20:57:32), y que las
  1.5.5 y 1.5.6 nunca corrieron en el juego.
