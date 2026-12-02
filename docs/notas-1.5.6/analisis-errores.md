# 1.5.6 — Análisis: errores, bloqueos y robustez en el juego real

Área «errores». Solo análisis: no se tocó `src/`, `motor/` ni `tools/` (salvo 6 escenas nuevas de medición,
`tools/banco/analisis156_errores_*.lua`). Armado propio en `dist156-errores/`.

Fuentes: el WTF de Toxic en esta máquina (solo lectura; aquí solo cifras, tipos y archivo:línea), las 48 copias
`respaldos/WTF-*.zip` (17/11 → 02/12), `Logs/` del juego, los mensajes de Toxic en las conversaciones (16/11 → 01/12),
las notas 1.5.1–1.5.5, la suite completa (`prueba.py`, 207 escenas) y 6 escenas nuevas.

## 1. Resumen

1. **Los errores de Lua ya no son el problema.** `/alfa errores` tiene 6 errores, todos de 1.3.7–1.3.9 (el último el
   24/11 04:30). Desde entonces, 8 días y 12 versiones (1.4.0 → 1.5.4) y unas 21 h de juego de Toxic sin uno solo
   anotado. En el banco: 207 escenas con 0 «errores al entrar», 7 días simulados con secretos y espías: 0.
2. **Lo que Toxic sí sufrió en el juego fue otra cosa**: botones que «no hacen nada» (5 reportes), Alfa quitándole el
   control (ratón, volumen, pestañas de profesiones, banco: 4 reportes) y bloqueos en pelea (1). Todos tienen ya su escena.
3. **Pero `/alfa errores` es ciego a dos de esas tres cosas**: los bloqueos solo viven en la memoria de la sesión
   (máx. 5, nunca se guardan) y los fallos dentro de los 3 159 `pcall` de Alfa no dejan rastro. Hay prueba del juego
   real (taint.log del 24/11) y una escena que lo reproduce.
4. **«SIN EFECTO» lleva meses sin dueño**: 72 botones hoy (112 en la 1.4.8), y cada nota dice «como siempre». ~55
   son a propósito (íconos que solo responden a Mayús+clic, selectores ya puestos, deslizadores); ~17 piden ojo humano.
5. Riesgos menores con cifra: un aviso real de Toxic con «Objeto 4127» en vez del nombre; 144 nombres de otros
   jugadores guardados por un módulo del motor que ya no existe; Alfa_Nucleo al 67 % del tope de textos por addon
   que el cliente ya trae escrito (apagado hoy); y la suite hoy da «con problemas» por una cuenta del banco sobrescrita.

## 2. Hallazgos, por impacto visible

### E1. «Le di clic y no hizo nada»: 72 botones mudos sin dueño (el reporte que más se repite)

- **Qué nota hoy el jugador.** Es lo que Toxic más reportó del juego real: «Cerrar mis misiones → Seguir no hizo nada»
  (19/11), «no funciona ese botón» (24/11), «le puse que me generara una ruta para esas 9 y no hace nada» (26/11),
  «esa opción de cambiarte las armas no funciona» (29/11), el ayudante de rotación «dejó de sugerir» (19/11).
- **Evidencia.** `prueba_botones.lua`: 810 botones, 0 con error, **72 SIN EFECTO** (`dist156-errores`). En la 1.4.8 eran
  112 (`docs/notas-1.4.8/f.md:75`). Las notas los dan por normales: «los 10 sin efecto no son de mis archivos»
  (`notas-1.5.1/misiones.md:69`), «14 sin efecto como siempre» (`notas-1.5.5/misiones.md:65`), igual en `motor.md:42` y
  `pesca.md:107`. La lista no está en `tools/botones.json` (solo «sin nombre» y «vacío sin salida»), así que nunca falla.
  Por archivo: `Kit/Basicos.lua` 34 (25 en `:1859`, el ícono de objeto, que solo responde a Mayús/Ctrl+clic; 9 en
  `:1118`, un selector que ya estaba en esa opción), `Kit/Piezas.lua` 11 (deslizadores), `Kit/Ventanas.lua:260` 8
  (la barra de título: solo Ctrl+rueda), `Kit/Armazon.lua` 3; y **17 en módulos** que piden ojo: `Rutas/VistaArbol.lua:500`
  «Recalcular» y `:364`, `Bolsas/Pagina.lua:439-440` «Bolsas/Banco» de Mejoras de equipo, `Manada/Pagina.lua:426`
  «Quiero unirme», `Momentos.lua:1122` «Ver mi plan», `Mundo/Mundo.lua:60` «Ir al mapa del juego», `Rutas/Pagina.lua:130`,
  `Comercio/VentanaOficios.lua:281` (×2), `Inicio/Inicio.lua:429`, `Lya/Guia.lua:442`, `Lya/Lya.lua:845`,
  `Enciclopedia/Ventana.lua:1522`, `Bienvenida/Ventana.lua:354`, `Kit/Bloques.lua:727`.
  Además, el detector (`prueba_botones.lua:45-75`) espía `A.Fire`, `A.Set`, `N.Set`, `K.Aviso`, `K.Menu`… pero no
  `N.PonerAjuste`, `N.Emitir`, `K.Anuncio` ni la flecha (`N.Viaje`): desde la 1.5.0 (sin motor) varias respuestas reales
  ya no se ven, y el ruido tapa a los mudos de verdad.
- **Propuesta.** (1) Espiar también `N.PonerAjuste`/`AlfaBase.PonerAjuste`, `N.Emitir`, `K.Anuncio`, `K.Copiar` y el
  destino de la flecha. (2) Marcar en el Kit lo mudo a propósito (`alfaSinEfecto = "mayus"`, «ya elegido»,
  deslizador) para que no cuente. (3) Los ~17 restantes: revisarlos uno por uno; el que de verdad no hace nada, que
  conteste (con `N.RespuestaDeClic`: «Ya estaba al día», «No hay nada que recalcular», «Esto se abre con Mayús+clic»).
  (4) Pasar SIN EFECTO a `tools/botones.json` con su razón: uno nuevo hace fallar `prueba.py`.
- **Cómo se va a notar.** Ningún botón mudo: cada clic hace algo o dice por qué no. La lista baja de 72 a 0 sin razón.
- **Esfuerzo** M (el triaje es lo largo). **Riesgo** bajo (solo agrega respuestas).
- **Prueba de banco.** La misma `prueba_botones.lua` con el detector ampliado; criterio: `SIN EFECTO nuevos: 0`.

### E2. `/alfa errores` no ve los bloqueos ni lo que falla dentro de un pcall

- **Qué nota hoy el jugador.** «Alfa no ha atrapado ningún error» (el vacío de `/alfa errores`) mientras algo no
  funciona; y cuando el juego dice «Alfa_X se ha bloqueado de una acción…», ni el jugador ni Toxic pueden saber
  después qué fue: al salir del juego se pierde.
- **Evidencia.**
  - **Bloqueos solo en memoria**: `src/Alfa_Nucleo/Errores.lua:497` (`local bloqueos = {}`, `MAX_BLOQUEOS = 5`), nunca
    van a `AlfaNucleoDB`; la ventana de `/alfa errores` (`llenar`, `:384-412`) ni los muestra; solo el reporte de la
    sesión (`Bienvenida/Reporte.lua:262`). El «Alfa_Bolsas se ha bloqueado» de la 1.5.0 (29/11) no dejó nada en
    ninguna de las 8 copias del WTF posteriores.
  - **Fallos tragados**: 3 159 `pcall(` en 484 archivos; 280 líneas son un `pcall(...)` suelto (sin mirar el
    resultado), 99 de ellas sobre funciones de la propia Alfa (p. ej. `Inicio/Ficha.lua:896` `pcall(Fi.Anotar)`,
    `Comodidades/MisionesAvisos.lua:142` `pcall(Av.Revisar)`, `Manada/Seguir.lua:116` `pcall(Nav.Mover, …)`,
    `Comercio/Precios.lua:738,757`, `Lya/Festejos.lua:160`). Las envolturas que sí avisan (`N.Correr`,
    `N.LlamarProtegido`, `N.Protegido`, `K.Llamar`) se usan 49 veces.
  - **Del juego real**: `Logs/taint.log` (24/11 23:01, Alfa 1.4.0): «An attempt to perform arithmetic on a secret
    value was blocked because of taint from Alfa - …/Travel.lua:1486», dentro de `pcall()` (`Travel.lua:1483`, desde
    `Seguir.lua:106` y el reloj). En el respaldo de 16 min después (`WTF-20261124-231723`) `/alfa errores` seguía con
    los mismos 6. Ese error existió y Alfa no se enteró.
  - **Escena** `analisis156_errores_silencio.lua` (el mismo error «de Alfa» en tres lugares): `Fi.Anotar` en pcall
    suelto → `/alfa errores +0`, manejador del juego `+0`; `Av.Revisar` → `+0 / +0`; un clic (`K.Llamar`) → `+1 / +1`.
    Las tres piezas sí se llamaron (1 vez cada una).
  - `taintLog` apagado: `WTF/Config.wtf` no lo tiene; el último `taint.log` es del 24/11.
- **Propuesta («caja negra»).**
  1. `N.Intentar(clave, fn, ...)`: un pcall que, si falla, anota en silencio (sin aviso ni ventana): clave, primera
     línea, versión, veces, contexto (`N.ContextoError`). Reemplaza los 99 `pcall` sueltos sobre funciones de Alfa
     (los que envuelven una función del juego que puede no existir se quedan).
  2. Guardar los bloqueos en `AlfaNucleoDB.errores.bloqueos` (los últimos 20, con versión, `where`, si fue en pelea).
  3. `/alfa errores` con tres bloques: errores, «fallos en silencio» y «el juego le bloqueó a Alfa»; el reporte de
     Lobo Malo los lleva (sin nombres, como hoy).
  4. Para cada versión que Toxic prueba: `/console taintLog 1` la primera noche y un `tools/taint.py` que lea
     `Logs/taint.log` y diga «0 líneas de Alfa» o cuáles.
- **Cómo se va a notar.** Se podrá decir con datos «una noche de juego: 0 errores, 0 bloqueos, 0 fallos en silencio»,
  y el reporte de un jugador llega con la causa (archivo:línea) aunque haya salido del juego.
- **Esfuerzo** M. **Riesgo** bajo (anotar no cambia lo que hace Alfa; cuidar que `N.Intentar` no avise en combate).
- **Prueba de banco.** `analisis156_errores_silencio.lua` debe pasar a «+1» en los tres casos; una escena que lance
  `ADDON_ACTION_BLOCKED`, haga `/reload` (BANCO_GUARDADAS, dos fases) y vea el bloqueo en `/alfa errores`.

### E3. Avisos que salen con «Objeto 4127» en vez del nombre

- **Qué nota hoy el jugador.** Un aviso de una sola vez con un número donde iba un nombre.
- **Evidencia.** En los avisos recientes guardados de Toxic (`AlfaNucleoCharDB.momentos.recientes`, 1 de 20 = 5 %):
  «Sigue la cadena — Te faltan 2 de 3 para terminar la cadena. Al final: Objeto 4127.» (01/12 01:48, Alfa 1.5.0). Sale de
  `Rutas/Cadena.lua:283-284` (`premioCorto` → `M.NombreObjeto`) con `Rutas/Base.lua:204` (`NombreProvisional`) porque
  el juego aún no tenía el nombre; el aviso no se rehace. Mismo patrón con «#id» en `Comercio/RecetasManada.lua:162,225`
  y `Comodidades/Mejoras.lua:151`; en el banco fiel, «Objeto 765 / Objeto 2450» en `Comercio/VentanaOficios.lua:281`.
- **Propuesta.** Antes de lanzar un aviso de una sola vez con un objeto, esperar su nombre (`N.ObjetoListo`, ya existe
  desde la 1.4.8) hasta 2-3 s; si no llega, quitar la frase del premio en vez de poner el número.
- **Cómo se va a notar.** Ningún aviso con números de objeto.
- **Esfuerzo** S. **Riesgo** bajo.
- **Prueba de banco.** Con `BANCO_FIEL=1` (los objetos llegan tarde): entregar una misión de cadena con el premio
  sin cachear → el texto de «Sigue la cadena» no contiene `Objeto %d` ni `#%d`.

### E4. Datos viejos del motor con 144 nombres de otros jugadores, que nadie lee

- **Qué nota hoy el jugador.** Nada a la vista; pero en su `WTF` hay nombres de desconocidos que Alfa guardó y ya no usa
  (y que podrían terminar pegados en un reporte o un respaldo compartido).
- **Evidencia.** `AlfaDB.update.probed`: **144 nombres** de otros jugadores con fecha (el último del 29/11); ningún
  archivo de `src/` ni `motor/` lee ni escribe `probed` (era del motor de antes de la 1.5.0). También huérfanos (0
  referencias): `AlfaDB.names` (caché de nombres de PNJ, 409 + 13, 26 KB), `gearScales`, `gearScaleSeq`, `transit`,
  `instanceHint`, `lineStyleKept`, `update.helloAt`; por personaje `AlfaCharDB.stepKeys` (30 KB), `shapes`, `ownShapes`,
  `shapeVersions`, `closedTabs`, `gone`, `guideEnds`… (~45 KB por personaje).
- **Propuesta.** Migración 10 «limpiar lo del motor viejo» (con respaldo antes, `Respaldos.lua`), probada en
  `prueba_ajustes.lua` con las cuentas viejas de `tools/banco/cuentas/`; y que `tools/fixture_wtf.py --revisar`
  avise si una cuenta trae nombres en `update.probed`.
- **Cómo se va a notar.** Archivos guardados sin nombres ajenos y ~70 KB menos por personaje que leer y escribir.
- **Esfuerzo** S. **Riesgo** bajo-medio (es borrar: solo claves con 0 referencias, y con respaldo).

### E5. El tope de objetos por addon que el cliente ya trae (apagado hoy)

- **Qué nota hoy el jugador.** Nada. Es un seguro: si Blizzard lo prende, Alfa dejaría de poder crear ventanas de golpe.
- **Evidencia.** `Logs/General.log` (01/12 21:43): «LimitedLuaResources: Enabled = false» y los topes por addon:
  Frame 10 000, FontString 5 000, Texture 40 000, Font 300, AnimGroup 2 000, Animation 5 000, Timer 500.
  Escena `analisis156_errores_recursos.lua` (`BANCO_FIEL`): al entrar, Alfa entera 216 marcos / 100 textos / 1 128
  texturas; tras abrir cada página y las ventanas grandes, **Alfa_Nucleo** (el Kit crea los controles de todos)
  **3 423 marcos (34 %), 3 382 textos (67 %), 21 679 texturas (54 %)**. Estable en la 2.ª y 3.ª vuelta (sin fuga); el
  salto de Alfa_Mundo (110 → 980 textos) es el mapa de Alfa al abrirse la 2.ª vez y luego queda fijo
  (`analisis156_errores_mapa_fuga.lua`: 6 aperturas, 407 marcos / 980 textos / 2 070 texturas siempre).
- **Propuesta.** Una línea «RECURSOS» en `prueba.py` (con esta escena) que falle al 80 % de cualquier tope; y, si un
  día se acerca, reusar filas (pools) en las listas largas. Hoy no hace falta más.
- **Esfuerzo** S (la revisión). **Riesgo** nulo.

### E6. La suite da hoy «con problemas» por una cuenta del banco sobrescrita (para el coordinador)

- **Qué nota.** Nadie en el juego; pero puede frenar o confundir el cierre de la 1.5.6.
- **Evidencia.** `tools/banco/cuentas/cuenta_migracion5.lua` aparece modificada (`git status`: M, hora 10:41 de hoy):
  ya no es la cuenta 1.4.0 (migraciones 1-5) sino un volcado con migraciones 1-9. Por eso el ESCENARIO 1 de la serie
  falla («la cuenta vieja ya traía la migración 6/7», «la misión fijada 783 no sigue fijada»). Con la copia de HEAD,
  `serie150_cuenta.lua` fases 1 y 2 pasan (7 pasos, 0 errores). Las herramientas copian a una carpeta temporal
  (`serie150.py:87-99`, `prueba.py:167-186`): la escribió alguien que corrió una escena con `BANCO_GUARDADAS`
  apuntando dentro de `tools/`.
- **Propuesta.** (Ya restaurada a git por el coordinador.) Que no vuelva a pasar: que `run.py` no acepte un
  `BANCO_GUARDADAS` dentro de `tools/` (o copie antes), y que `prueba.py` compare el hash de
  `tools/banco/cuentas/*.lua` con git. (Este análisis solo usó una copia en una carpeta temporal.)
- **Esfuerzo** S. **Riesgo** nulo.

### E7. Avisos de los revisores que son falsas alarmas (y tapan a los de verdad)

- **Evidencia.** `prueba_137b_bugs.lua` imprime 5 «AVISO (otra área)» por `IsInInstance() == true` sin revisar el
  secreto (`Rutas/Ligero.lua:221`, `Rutas/Escolta.lua:45`, `Rutas/SalirZona.lua:47`, `Rutas/Pendientes.lua:35`,
  `Comercio/Precios.lua:992`), pero la documentación del juego no marca `IsInInstance` como secreta
  (`referencia/.../InstanceDocumentation.lua:170-178`, sin `Secret*`). Y `tools/trampas.json` acepta 10
  `tonumber(N.Leer(...))` que no truenan: `N.Leer` devuelve un valor (`nil`) y `tonumber(nil)` es válido en Lua 5.1
  (el error real del 21/11, «tonumber (value expected)», era un `tonumber()` sin argumento). La velocidad
  (`GetUnitSpeed`, `SecretWhenUnitStatsRestricted`, la del error real del 24/11) ya se lee bien en todos sus usos
  (`Viaje/Velocidad.lua:68`, `Rutas/Montura.lua:59`, `Bienvenida/EscritorioPaneles.lua:554`).
- **Propuesta.** Que la lista de funciones secretas del banco salga de los `Secret*` de la documentación más lo medido
  en el juego, y quitar las 15 falsas alarmas: así un AVISO nuevo siempre es de verdad.
- **Esfuerzo** S. **Riesgo** nulo.

### E8. Pelea al azar en el banco (prevención)

- **Evidencia.** La paridad prueba en pelea solo 3 acciones (`paridad.lua:615-655`: botín con bolsas abiertas,
  páginas, morir). El bloqueo real de la 1.5.0 vino de un evento (`BAG_UPDATE`), no de un clic. Hoy está bien: la
  escena `analisis156_errores_botones_pelea.lua` clica **708 botones en plena pelea** (`BANCO_FIEL`, lo protegido
  heredado) con **0 bloqueos y 0 errores**, y el día de 7 días con espías da 0 bloqueos. Las 91 llamadas a
  `SetAttribute` que revisé a mano tienen su guarda en quien las llama (`Curacion/Marcos.lua` por
  `N.FueraDeCombate`, `Bolsas/Cambio.lua:246`); los atajos (`SetOverrideBinding*`), las CVars y `EquipItemByName`, igual.
- **Propuesta.** `BANCO_PELEA=azar` (como `BANCO_SECRETOS=azar`): `prueba_140_dia` y la serie entran y salen de pelea
  en momentos al azar con semilla fija; criterio `BLOQUEOS_BANCO = 0`.
- **Esfuerzo** S-M. **Riesgo** nulo.

### E9. «Para revisar en el juego» de la 1.5.1 a la 1.5.5 que son riesgo de verdad

De ~60 puntos, casi todos son de función o de vista (la flecha, los barcos, los textos). Los que tocan errores o
tirones:
- **El primer clic que carga los datos de Alfa** (`notas-1.5.2/desuello.md` #6, `1.5.3/desuello.md` #6,
  `1.5.5/caza.md` #5: «sin tirón en plena pelea»): es el único con riesgo de tirón visible; nadie lo midió en el
  juego. Pasarlo al área de rendimiento con cifra (ms del primer `AlfaDatos.Cargar`).
- **«Atenuar» en pelea deja clicar enemigos y girar la cámara** (`1.5.1/misiones.md` #4): es la familia del bug más
  grave de la 1.4.0 (el ratón); el banco lo cubre (`raton.lua`, `prueba_141_raton`), pero conviene verlo una vez.
- **La Alianza en las naves de Isla Zephras** (`1.5.3/zephras.md` #5, `1.5.5/viajes.md` #4): si no puede subir, la
  flecha manda a un callejón sin salida (lo aprende tras dos esperas). No es un error de Lua, pero se siente como uno.
- Los 15 de la 1.5.0 (`j01`–`j15`) están marcados «ok» en `tools/banco/referencia/revisado_en_juego.json`.

## 3. Lo que está bien (no tocarlo)

- **Cero errores de Lua en el juego desde el 24/11 04:30**: 8 días, 12 versiones, ≈21 h de juego del personaje de
  Toxic del 25/11 al 01/12 (`inicio.camino.dias`: 74 619 s), más parte del 24/11. Los 6 errores reales (1.3.7–1.3.9) eran
  3 de secretos, 2 de orden de carga y 1 de llamada a nil; todos tienen su escena.
- **Secretos, cerrado**: la escena `analisis156_errores_secretos.lua` (todas las funciones en secreto; entrar, pelea,
  grupo, mazmorra con jefe, morir, cada página y un minuto de reloj) lanza **0** errores de secreto, ni siquiera
  tragados por un pcall (espía en `error`, control que sí cuenta 1). `analisis156_errores_dia.lua` (el día de 7 días con
  espía en `pcall` y en `error`): 0 tragados, 0 secretos, 0 tareas apagadas, 0 bloqueos.
- **207 escenas con «errores al entrar: 0»**; `RESTRINGIDAS: 283 funciones, 0 usos sin revisar`.
- **Cada reporte real de Toxic tiene su escena**: compra de pestaña del banco (5 escenas), cambiar armas (7), «Cerrar mis
  misiones» (17), volumen (8), pestañas de profesiones (2), «Vuelve a tu cuerpo» (4), el ratón (`raton.lua`).
- **El manejador de errores** se pone delante sin quitar al del juego, sigue a BugGrabber, no repite, no guarda nombres
  y anota el contexto (página, pelea, instancia, tarea). Los clics del Kit (`K.Llamar`) sí avisan.
- Ninguna migración saltada (`AlfaDB.alfaMigraciones` 1-9, todas hechas); `buzon.pendientes` vacío; «Lo que me
  perdí» vacío.

## 4. Ideas grandes

- **«Salud de Alfa» por sesión** (M-L): sobre E2, sumar los tirones (lo que tarda cada oyente de evento y cada tarea
  del reloj por encima de 50 ms, con `debugprofilestop`) y una línea en `/alfa rendimiento`: «Esta sesión: 0 errores,
  0 bloqueos, 0 fallos en silencio, 2 tirones (el peor, 80 ms en X)». Con `tools/salud.py` leyendo el WTF de Toxic,
  cada versión trae su «noche de juego» medida sin hacerlo a mano como este análisis.
- **Revisar en el juego con lista corta y en orden** (S): de los ~60 puntos de 1.5.1–1.5.5, dejar 5-8 por versión en
  `en_juego.json` (como los 15 de la 1.5.0), empezando por los de E9.

## Escenas nuevas (solo miden; no las corre `prueba.py`)

| Escena | Qué mide | Resultado hoy |
|---|---|---|
| `analisis156_errores_secretos.lua` | errores de secreto lanzados (tragados o no) en un recorrido con todo en secreto | 0 (control: 1) |
| `analisis156_errores_dia.lua` | `prueba_140_dia` con espías en `pcall` y `error` | 0 tragados, 0 secretos, 0 bloqueos (control: 1) |
| `analisis156_errores_silencio.lua` | un error «de Alfa» en dos pcall sueltos y en un clic | +0, +0, +1 en `/alfa errores` |
| `analisis156_errores_botones_pelea.lua` | `prueba_botones` con `InCombatLockdown = true` | 708 botones, 0 bloqueos, 0 errores |
| `analisis156_errores_recursos.lua` | marcos/textos/texturas por addon contra los topes del cliente | Alfa_Nucleo 34 % / 67 % / 54 % |
| `analisis156_errores_mapa_fuga.lua` | el mapa de Alfa abierto y cerrado 6 veces | sin fuga (fijo desde la 2.ª) |

Correr: `ALFA_DIST=dist156-errores python -I tools/escena.py <escena>` (después de `tools/build.py`).
