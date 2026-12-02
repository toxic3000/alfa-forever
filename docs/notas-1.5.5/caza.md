# 1.5.5, equipo A: la caza sin pendientes

Los pendientes de `docs/notas-1.5.2/desuello.md`, `docs/notas-1.5.3/desuello.md` y `docs/notas-1.5.4/caza.md`.

## Qué se hizo

**1. La línea de la vuelta en el minimapa** (`src/Alfa_Mundo/Pines.lua`)
- `trazarMini`: las capas con `op.enlaces` dibujan su línea en el minimapa, con contorno, bajo los pines (nivel del minimapa + 4; los pines van en + 5), en un marco propio sin ratón. Cada tramo se proyecta con `Pn.Proyectar` y se recorta a la orilla: al círculo (`Pn.RecortarCirculo`) o al cuadro si el minimapa es cuadrado (`Pn.RecortarCaja`, Liang-Barsky), 2 px adentro.
- Barata: corre dentro del dibujo del minimapa de siempre (que ya solo corre al moverte, girar o cambiar el zoom) y **solo se rehace** si te moviste al menos un píxel del minimapa, el giro cambió más de 0,004 rad, cambió el zoom/forma/tamaño o cambió alguna capa (`MM.version`). Si no, las líneas se quedan. Un tramo que no toca el minimapa no crea nada. `MM.trazo` (`n`, `trazos`, y las puntas de cada tramo) para el banco.
- Se esconde con el minimapa, sin tu posición, al ocultar Alfa y cuando no hay capas con enlaces.

**2. La vuelta en el mapa del continente y de zonas vecinas** (`Pines.lua`)
- `enMapa` guarda también dónde cae cada pin **aunque sea fuera del mapa** (`e.rx`, `e.ry`), y `trazarMundo` recorta cada tramo a la orilla del mapa (`recortarCaja` en 0-100). Así, en el mapa de una zona vecina sale el pedazo de línea que la cruza, y en el del continente la vuelta entera (los pines ya salían si caían dentro; ahora la prueba lo cuida). Los pines que caen fuera del mapa siguen sin salir.
- El mapa de Alfa (`Marcas.lua`) es un mapa continuo y ya dibujaba la vuelta en cualquier vista desde el zoom 0 (`CAPAS_MOTOR`), con su recorte a la vista: **no hizo falta tocarlo**.

**3. «No se desuella»** (`src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Manada/Aprende.lua`, `tools/aprende.py`, `tools/datos.py`)
- `Ap.AlError` (UI_ERROR_MESSAGE): cuando el juego dice que ese cuerpo no se desuella (el texto de `SPELL_FAILED_TARGET_UNSKINNABLE`, o ese nombre en `GetGameMessageInfo`), el cuerpo (tu blanco o el del ratón, muerto, PNJ) cuenta como un fallo. Con `Ap.FALLOS_NO_DESUELLA` (2) **cuerpos distintos** la criatura queda `ds = 0` (`nd` = cuántos fallaron). Por qué dos: un cuerpo que alguien ya desolló da el mismo error. Los cuerpos que desollaste tú (`Ap.Pelado`, desde el botín de Desuello) no cuentan.
- **No se confunde con «habilidad muy baja»** (`SPELL_FAILED_LOW_CASTLEVEL`): ese error no hace nada (esa sí se desuella). Tampoco cuenta en combate ni en instancias (como todo Aprende), ni para criaturas de las bases (como `ds = 1`), ni si alguien ya la desolló (lo local o el paquete con campo 10 = 1). Nada de globos (tooltips).
- `Ap.EsDesollable` → `"no"`; `Ap.Info(...).noSeDesuella`; `AD.Info` de una del paquete por confirmar (campo 10 = 2) que no se dejó → `porConfirmar = false, noSeDesuella = true`; `AD.DesollablesPorConfirmar` ya no las trae: **salen de la caza**. Lo desollado manda: si después alguien la desuella, `ds = 1`.
- La manada: el mismo mensaje `1g|c|…|<desuella>` ahora lleva `0` (antes solo vacío o `1`; un Alfa de antes ya aceptaba 0-1 en ese campo y lo ignora). Vale con dos lobos; nunca borra lo que tú desollaste.
- `tools/aprende.py`: `ds = 0` → `"desollable": 0` (si otra cuenta la desolló, gana el 1). `tools/datos.py`: `"desollable": 0` → campo 10 = 0 aunque sea bestia (cuenta «bestias que no se desuellan»). Probado con datos de mentira en el scratchpad (`aprende.criatura` + `datos.sumar_aprendido`: falló → 0, falló y otra cuenta la desolló → 1, solo vista → 2). El ESQUEMA no cambia. **No corrí `datos.py`** (no hay `aprendido.json` con esto todavía).

**4. Nombres en el aviso** (`src/Alfa_Recoleccion/Desuello.lua`)
- Los nombres salen de lo que el juego ya sabe en vivo (`AlfaDatos.Nombre`: lo aprendido al verlas, o el juego), las más comunes de la zona primero (`z.cuenta`). Las que el juego aún no sabe se le piden (`AlfaDatos.PedirNombre`, la cola de siempre: de a pocas por segundo, fuera de combate). Nada de webs ni de textos de Blizzard en los paquetes.
- Si no sabe ninguno: `De.QueHay(z)` → «Aquí hay bestias de nivel 12 a 18.» («criaturas» si alguna no es bestia; un solo nivel: «de nivel 12.»).
- El cuadro de cada coto del mapa (mapa de Alfa, del juego y minimapa) ahora dice qué hay, leído en vivo: en cuanto llegan los nombres, salen ahí (`vuelta.zona`).

**5. El aviso de color sin los datos cargados** (`Desuello.lua`, `Llevar.lua`)
- `De.AlSubir`: si los datos de Alfa no están cargados, los carga él con `Ll.PrepararDatos(true)` (nuevo parámetro: `AD.Cargar(true)`, sin los índices al revés, que el aviso no usa). Ya corre fuera de combate (`N.FueraDeCombate`). **Al entrar no**: sin habilidad de antes (el primer `SKILL_LINES_CHANGED`) no hay nada que comparar; y mientras `N.Entrando()`, espera `De.ESPERA_ENTRADA` (30 s) y vuelve a mirar con la habilidad de antes.

**6. `Trayecto.lua` → `K.OPACIDAD.tarjeta`**: ya estaba hecho (línea 821, `alfaFondo = K.OPACIDAD.tarjeta`, de la 1.5.1); no quedaba ningún 0.92. La prueba lo cuida (paso 6).

**7. El mapa de Alfa en vivo (encargo extra del coordinador, captura de Toxic en Ventormenta)** (`src/Alfa_Mundo/Trayecto.lua`, `Marcas.lua`)
- **(a) La línea empezaba en la entrada de la ciudad.** Lejos del camino dibujado (más de 150 yd: dentro de una ciudad que el camino no pisa, o mientras la flecha rehace el suyo) la línea salía del principio del camino. Ahora `avanzar(..., sinTope)` busca el pedazo que te queda más cerca de los que siguen (sin guardarlo) y la línea **sale siempre de ti**.
- Sale de **tu marca** (`Tr.YoEnVista`: el mismo `Geo.Jugador` con el que Marcas.lua te dibuja, tu mapa de ahora, también el de Ventormenta dentro de Elwynn), no de otra cuenta de tu lugar.
- El pedazo que sale de ti **sigue a tu marca en cada cuadro**: `Tr.MoverInicio(x, y)` (lo llaman `Mc.MoverYo` y el dibujo de tu marca) solo mueve la punta de salida de esa línea y su contorno; la ruta entera se recorta como siempre cada 4 yd (`MOVIDO`). Nada pesado por cuadro.
- **La ruta se rearma cuando la flecha rehace su camino:** la clave de cada tramo llevaba solo la versión y cuántos puntos; un camino nuevo con los mismos puntos no se rearmaba y el mapa seguía con el viejo. Ahora lleva también dónde empieza y acaba.
- **(b) La ficha decía otra distancia que la flecha** (2350 contra 2494). Ahora dice lo que dice la flecha: su última muestra (`N.Viaje.Muestra`, lo que queda del camino) escrita igual (sin redondear), y el tiempo con `Seguimiento.Remaining(dist, medido)` como la flecha (sin ruta: distancia / tu velocidad, ×1,25 si no va por camino). Con tramos después del de ahora (barco, vuelo) se suman sus largos. Si la flecha no está caminando (en vuelo, en un barco, escondida), lo de antes. `Tr.ComoLaFlecha(lst)`.
- **Cómo se lee la muestra de la flecha sin tocar motor/:** si `N.Viaje.UltimaMuestra` existe, esa; si no, Trayecto envuelve `N.Viaje.Muestra` (pasa todos los valores igual y solo anota estado, distancia y «medido»; nunca envuelve una envoltura; se vuelve a mirar en cada latido del mapa). Muestra vigente 2 s (`Tr.MUESTRA_VIGENTE`).

**Textos:** 4 nuevos (inglés en `src/Alfa_Recoleccion/Textos.lua`), 7 traducciones en `textos/<loc>/Alfa_1.5.5-caza.json`; corrí `textos.py generar`: `estado` 0 faltan, `aldia` 0 atrasados. No hay ajuste nuevo.

## Archivos

`src/Alfa_Mundo/Pines.lua`, `Trayecto.lua`, `Marcas.lua` (CRLF conservado; solo el gancho de tu marca), `src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Manada/Aprende.lua`, `src/Alfa_Recoleccion/Desuello.lua`, `Llevar.lua`, `Textos.lua`, `tools/aprende.py`, `tools/datos.py`, `textos/<loc>/Alfa_1.5.5-caza.json`, `tools/banco/prueba_155_caza.lua` y `prueba_155_mapa_vivo.lua` (nuevas), `tools/banco/prueba_121.lua` (ajustada, ver abajo). Sin tocar: `DatosPropios.lua` (lo de AlfaDatos va por las envolturas de Aprende.lua). `src/Alfa_Nucleo/Idiomas/*.lua` los reescribió `textos.py generar` (traen también lo de los demás equipos).

## Prueba

`tools/banco/prueba_155_caza.lua`, 6 pasos: (1) la línea en el minimapa: sale, dentro de la orilla (cuadrado y redondo), no se rehace con un pasito de menos de un píxel ni sin moverte, sí con 60 yd, un tramo lejano no sale, se va al parar; (2) mapa del juego de Elwynn con dos cotos fuera, uno a cada lado: sale 1 tramo recortado y ningún pin; el continente (1415): la vuelta entera, cotos y línea; (3) «no se desuella»: «habilidad muy baja» no marca, un cuerpo no basta, el mismo cuerpo dos veces no cuenta, en combate nada, el segundo cuerpo marca; `AD.Info`, `AD.Desollables`, `AD.DesollablesPorConfirmar`, `De.Criaturas`; por nombre de `GetGameMessageInfo`; desollarla después gana; criatura de las bases no se toca; la del paquete (campo 10 = 2) sale de la caza; manada: mensaje con `|0`, un lobo espera, dos marcan, no borra lo desollado; (4) `De.QueHay` (rango, un nivel, «criaturas»), el aviso sin nombres dice el nivel y pide los nombres, el cuadro del coto dice el nivel y luego el nombre; (5) el aviso de color carga los datos (sin índices) y avisa; al entrar y con `N.Entrando()`, no; (6) Trayecto con `K.OPACIDAD.tarjeta`.
- `python -I tools/falla_antes.py prueba_155_caza.lua`: **sí falla con HEAD** (pasos 1, 2, 3, 4 y 5; el 6 ya estaba hecho).
- Con el arreglo (`ALFA_DIST=dist155-a`): 7 pasos, 0 errores.

`tools/banco/prueba_155_mapa_vivo.lua` (el mapa en vivo): (1) lejos del camino, la línea sale de tu marca (no del principio del camino; tu marca a propósito no cae justo en tus yardas, como dentro de una ciudad); (2) al moverte se recorta desde donde estás; (3) un pasito de tu marca y la línea va con ella en el cuadro; (4) la ficha dice exactamente la distancia de la flecha (2494 yd, y 2350 cuando la flecha cambia) con su tiempo; (5) la flecha rehace su camino con los mismos puntos y el mapa dibuja el nuevo.
- `falla_antes.py`: **sí falla con HEAD** (pasos 1 a 5). Con el arreglo: 6 pasos, 0 errores.

## Escenas viejas (dist155-a, todas 0 errores)

prueba_154_caza, prueba_153_desuello, prueba_152_desuello, prueba_147_recoleccion, prueba_150_recoleccion, prueba_151_mapa, prueba_151_mapa_servicios, prueba_147_aprende, prueba_letras, prueba_150_mundo, prueba_140_mundo, prueba_146_datos_propios, prueba_146_datos_juego, prueba_142_economia, prueba_141_materiales, prueba_150_mapa_aspecto, prueba_150_o3b_mapa, prueba_150_o3b_misionesmapa, prueba_150_o3b_raros, prueba_150_social, prueba_150_terreno, prueba_150_datos_enciclopedia, prueba_151_oficios, prueba_humedales; prueba_botones con `BANCO_PAGINAS=recoleccion` (156 probados, 0 con error, 11 sin efecto, como antes).

Del mapa en vivo: prueba_121 (**ajustada a propósito**: su marca del banco caía en otro lado que sus yardas; ahora `Geo.Jugador` sale de las mismas yardas, como en el juego; su revisión «la línea empieza justo donde estás» sigue igual), prueba_151_mapa, prueba_150_o3b_mapa, prueba_137c_mundo, prueba_149_b_mundo, prueba_150_mundo, prueba_149_flecha, prueba_151_navegacion, prueba_140_mundo, prueba_150_mapa_aspecto, prueba_150_terreno, prueba_letras; prueba_botones con `BANCO_PAGINAS=mundo` (160 probados, 0 con error, 15 sin efecto): todas 0 errores.

Guardianes: `sin_polestar.py` 0, `revisar.py` sin errores, `trampas.py` 0 nuevas, `globales.py` 0, `latidos.py` 0, `textos.py aldia` 0 atrasados. `fabrica.py`: 907 rutas, 0 cambios, **2 nuevas que no son mías** (no agregué ajustes). `legal.py`: 1 aviso por `src/Alfa_Viajes/Transportes.lua` (de otro equipo).

## Para el coordinador

- `tools/mapa.py` puede decir «MAPA atrasado» (funciones nuevas: `Ap.AlError`, `Ap.Pelado`, `De.QueHay`, `De.Nombres`, `Pn.RecortarCaja`, `Pn.RecortarCirculo`, `Tr.ComoLaFlecha`, `Tr.YoEnVista`, `Tr.MoverInicio`, `Tr.EnvolverMuestra`): correr `python -I tools/mapa.py` al juntar.
- Cuando haya criaturas aprendidas: `.venv/Scripts/python -I tools/aprende.py`, `python -I tools/datos.py`, `python -I tools/legal.py --huellas`.
- `Pines.lua` lo usa todo el mapa: lo nuevo solo se activa con `op.enlaces` (hoy solo la vuelta de caza); el recorte en el mapa del juego es el mismo para cualquier capa con enlaces.
- **Para el equipo B (motor/Alfa/Viaje):** la ficha del mapa lee la última muestra de la flecha envolviendo `N.Viaje.Muestra` desde `Trayecto.lua` (no toqué motor/). Si exponen `V.UltimaMuestra() -> est, dist, medido` (lo último que devolvió `V.Muestra`), Trayecto la usa sola y deja de envolver. Si cambian lo que devuelve `V.Muestra`, la envoltura pasa todos los valores igual.
- La línea del mapa del juego y del minimapa (`LineaJuego.lua`, con `Tr.Avance`) sigue como antes: `Tr.Avance` no cambió (sin el «lejos del camino»), para no mover lo que prueban prueba_150_o3b_mapa y prueba_151_mapa.

## Lo que no se pudo (o se dejó a propósito)

- **«No se desuella» solo se aprende si alguien intenta Desuello sobre el cuerpo.** El juego no deja desollar con clic derecho un cuerpo que no se desuella (ni siquiera lanza el hechizo), así que el error solo sale si lanzas Desuello a mano (desde el libro, una barra o una macro) con ese cuerpo de blanco. Sin leer globos no hay otra señal. Mientras nadie lo intente, la bestia sigue «por confirmar» con media fuerza (como en la 1.5.4). Si Forever no manda ese error con ese texto ni ese nombre, no se aprende nada (no hace daño).
- Los pines que caen fuera del mapa de una zona vecina no salen (solo el pedazo de línea que la cruza): un pin en la orilla confundiría con un lugar de esa zona.
- Los nombres que llegan después no cambian el aviso que ya salió (se ven en el cuadro de cada coto y en el aviso de la próxima vez).

## Para revisar en el juego

0. **El mapa en vivo (lo de la captura):** dentro de Ventormenta, con una ruta a Elwynn y el mapa de Alfa abierto en Elwynn: la línea sale de tu marca (no de la entrada de la ciudad); al caminar, la línea va pegada a tu marca y se recorta; la ficha arriba a la izquierda dice **la misma distancia que la flecha** (y cambia con ella).

1. «Subir Desuello» y mira el **minimapa**: la línea de la vuelta une los cotos y se corta en la orilla (redondo y, si usas otro addon que lo haga cuadrado, cuadrado); al caminar se mueve con los pines, sin tirones, y gira bien con «Rotar minimapa».
2. Abre el mapa del juego (M) en el **continente** y en una **zona vecina**: la vuelta sale entera en el continente y el pedazo que cruza la vecina se corta en su orilla.
3. Con una bestia propia de Forever que no se deje: márcala muerta y lanza Desuello desde el libro de hechizos en **dos cuerpos distintos**. `/dump AlfaNucleoDB.aprende.p[<id>]` debe tener `ds = 0` y ya no salir en «Subir Desuello». Con una que sí se desuella pero te falta habilidad, no debe marcarse.
4. En una zona con bestias que el juego aún no conoce: el aviso dice «Aquí hay bestias de nivel X a Y.»; pasa el ratón por un coto del mapa un rato después: ya dice sus nombres.
5. Haz `/reload` sin abrir el mapa ni Recolección, sal a cazar y sube Desuello hasta que tu zona se ponga verde: debe salir el aviso «¡Desuello N!» (antes no salía si no habías cargado los datos), sin tirón en plena pelea.

## CHANGELOG

- Español: **El mapa de Alfa, en vivo:** la línea de la ruta sale siempre de donde estás (también dentro de una ciudad, aunque el camino empiece en su entrada), va pegada a tu marca mientras caminas, y la cajita del mapa dice la misma distancia y el mismo tiempo que la flecha.
- English: **Alfa's map, live:** the route line always starts where you are (inside a city too, even if the path starts at its gate), sticks to your marker as you walk, and the map's little box shows the same distance and time as the arrow.

- Español: **La vuelta de caza, ahora también en el minimapa:** la línea que une los cotos de «Subir Desuello» sale en el minimapa, cortada en su orilla, y en el mapa del continente o de una zona vecina.
- Español: **Alfa aprende qué bestias no se desuellan:** si intentas desollar una bestia de Forever y el juego dice que no se puede (en dos cuerpos distintos), sale de la caza; tu manada te lo comparte. Que te falte habilidad no cuenta: esa sí se desuella.
- Español: El aviso de «Subir Desuello» dice qué hay en la zona aunque el juego aún no sepa sus nombres («bestias de nivel 12 a 18»), y el cuadro de cada coto del mapa los dice en cuanto llegan.
- Español: El aviso al subir Desuello ya sale aunque no hayas abierto antes el mapa ni Recolección.
- English: **The hunting loop on the minimap too:** the line joining the "Level Skinning" spots now shows on the minimap, cut at its edge, and on the continent map or a neighboring zone's map.
- English: **Alfa learns which beasts can't be skinned:** if you try to skin a Forever beast and the game says it can't be (on two different corpses), it leaves the loop; your pack shares it. Lacking the skill doesn't count: that one can be skinned.
- English: The "Level Skinning" alert says what's in the zone even when the game doesn't know their names yet ("beasts of level 12 to 18"), and each spot's tooltip on the map shows the names as soon as they arrive.
- English: The Skinning level-up alert now shows up even if you haven't opened the map or Gathering first.
