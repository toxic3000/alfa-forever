# 1.5.3, equipo A: la caza completa de Desuello

Los cuatro pendientes de `docs/notas-1.5.2/desuello.md`.

## Qué se hizo

**1. Vuelta de caza (`src/Alfa_Recoleccion/Desuello.lua`, `Ruta.lua`).** «Subir Desuello» ya no manda la flecha a un solo coto:
- `De.Cotos(z, n)`: hasta `De.VUELTA_MAX` (6) cotos de la zona elegida, del más lleno al menos, separados `De.VUELTA_SEPARA` (250 yd), con al menos `De.VUELTA_MINIMO` (3) criaturas y un 30 % del mejor. Las densidades se calculan una vez por zona (`De.Coto` ahora es el primero de `De.Cotos`: mismo resultado que antes).
- El orden lo pone `Ruta.Ordenar(lista, x, y)` (nuevo, en `Ruta.lua`): el mismo vecino más cercano + 2-opt de las rutas de nodos, empezando por el coto más cercano a ti, corrido de una vez en su propia corrutina (con ≤ 6 paradas no pasa de un par de ms). `Ruta.LlevarA` ahora devuelve el destino de `N.Viaje.Destino` (para saber si la flecha sigue en lo nuestro).
- La flecha va de coto en coto (`N.Ticker("recoleccion.desuello", 1, De.Vigilar)`): al llegar (70 yd) y desollar `De.PIELES` (6), o si pasan `De.SIN_PIELES` (120 s) sin desollar ni pelear, pasa al siguiente con un mensaje corto. Clic en la flecha = siguiente coto (`N.Viaje.OtroLugar`, `De.Gancho`, igual que las rutas de nodos). Las pieles se cuentan con tu hechizo de Desuello (lo oye `Alfa_Nucleo/Aprende.lua`, `Ap.AlDesollar`).
- Se para con «Parar la vuelta» (botón del aviso), `/alfa recoleccion parar` (primero la vuelta, si no la ruta de nodos), `AlfaRecoleccion.PararDesuello()`, o sola si la flecha pasa a otra cosa («La flecha ya no sigue tu vuelta de caza.»).
- El aviso «A subir Desuello» explica la vuelta; la flecha dice «Coto 2 de 5: bestias para desollar en …».

**2. Bestias propias de Forever (`src/Alfa_Nucleo/Aprende.lua`, `DatosPropios.lua`, `src/Alfa_Manada/Aprende.lua`, `tools/aprende.py`, `tools/datos.py`).**
- Al ver una criatura que las bases no traen (PNJ ≥ 200000 o sin lugar en las bases; blanco o ratón, fuera de combate e instancias, como siempre), `Ap.AlVerUnidad` guarda además en `p[npc]`: `ct` (2.º valor de `UnitCreatureType`, el id del juego: 1 bestia…), `l1`/`l2` (`UnitLevel` más bajo y más alto visto), `rk` (`UnitClassification` → 0-4 como las bases). Todo con `N.LeerNumero`/`N.Secreto`: un secreto no guarda nada.
- Desollable: `UNIT_SPELLCAST_SUCCEEDED` del jugador (por `N.DeUnidad`) con el hechizo de Desuello (8613/8617/8618/10768, u otro con el mismo nombre en tu idioma, `Ap.EsDesuello`) y el botín que abres en los 3 s siguientes (`GetLootSourceInfo`): esa criatura queda `ds = 1`. Nada de leer tooltips.
- `Ap.Criatura`, `Ap.Info`, `Ap.Desollables`, `Ap.AnotarCriatura`, `Ap.AlDesollar(fn)`. Envuelve `AlfaDatos.Info` (si las bases no la tienen, lo aprendido, `fuente = "aprendido"`) y `AlfaDatos.Desollables` (bases + aprendidas). Cuentan como desollables las que desollaste y las **bestias** (en el clásico casi todas se desuellan; `seguro = false` si no la has desollado).
- `AlfaDatos.OlvidarLugares(ref)` (nuevo): al aprender un lugar, `AD.Lugares` lo vuelve a armar (antes guardaba «ninguno» toda la sesión para lo que las bases no tienen, y la bestia recién vista no salía en su zona).
- La manada: Red `1g|c|<npc>|<tipo>|<nivel mín>|<nivel máx>|<rango>|<desuella>` (solo bestias o desolladas; espera 120 s en la cola para salir con todos los niveles juntos). Vale con dos lobos, como lo demás. Un Alfa de antes lo cuenta como «malo» y lo ignora (no truena).
- `tools/aprende.py`: nueva clave `"criaturas": { id: { tipo, nivel: [mín, máx], rango, desollable } }` (de `ct/l1/l2/rk/ds`). `tools/datos.py` (`sumar_aprendido`): las mete en `pnj_info` donde las bases no tienen nada (campos 1-3, 9 y 10). Un `aprendido.json` o SavedVariables viejos se leen igual. En los datos solo va desollable = 1 si alguien la desolló (las bestias sin desollar van con tipo 1 y desollable 0). Probado con dos SavedVariables de mentira (en el scratchpad).
- Formato guardado: mismos registros `p[npc]`, con campos nuevos opcionales; nada de migración.

**3. Aviso al cambiar de color (`Desuello.lua`).** Con el ajuste de siempre `recoleccion.avisoNuevo` («Avisar al poder recolectar algo nuevo»; **no hay ajuste nuevo**, `fabrica.py`: 0 cambios): en `SKILL_LINES_CHANGED` (0,8 s después, fuera de combate) `De.AlSubir` compara tu Desuello de antes y de ahora (`De.Cambio`): si la zona donde cazas (la de la vuelta, o donde estás) tenía criaturas naranjas/amarillas y ya no, aviso «En X ya casi nada te da puntos. Ahora te conviene Y (criaturas de nivel a–b).»; si la mejor zona cambió, «Ya te dan puntos criaturas nuevas. Ahora te conviene Y…». Botón «Llévame» (`De.Llevar({ zona })`). Una sola voz: `K.Aviso` con `prioridad = "util"`, `suceso = recoleccion.desuello.color.<mapa>` (una vez por hora y zona). Solo si los datos de Alfa ya están cargados (nada pesado al subir; `De.Zonas` sin tu lugar, `op.sinLugar`).

## Archivos

`src/Alfa_Recoleccion/Desuello.lua`, `Ruta.lua` (`Ruta.Ordenar`, `LlevarA` devuelve el destino), `Recoleccion.lua` (`/alfa recoleccion parar`), `Textos.lua` (10 textos en inglés); `src/Alfa_Nucleo/Aprende.lua`, `DatosPropios.lua` (`AD.OlvidarLugares`); `src/Alfa_Manada/Aprende.lua`; `tools/aprende.py`, `tools/datos.py`; `textos/<loc>/Alfa_1.5.3-desuello.json` (7 idiomas; `textos.py estado`: 0 faltan); `tools/banco/prueba_153_desuello.lua`.

## Prueba

`tools/banco/prueba_153_desuello.lua`: (1) la vuelta: varios cotos separados, la flecha al coto 1, llegar + 6 pieles con el hechizo de verdad → coto 2, clic en la flecha → coto 3, coto vacío → siguiente, la flecha en otra cosa suelta la vuelta, `/alfa recoleccion parar`; (2) Aprende: bestia de Forever 14-16, humanoide desollado (ds), botín sin Desuello (no), secretos (nada), `AD.Info`/`AD.Desollables` y la zona en Subir Desuello; (3) la manada: mensaje `c`, dos lobos, datos sin sentido; (4) el aviso: «gris» al pasar de 60 a 150 en Dun Morogh, nada sin cambio, «Llévame» lleva a la zona, apagado no avisa.
- `python -I tools/falla_antes.py prueba_153_desuello.lua`: **sí falla con HEAD** (pasos 1, 2, 3 y 4).
- Con el arreglo (`ALFA_DIST=dist153-a`): 5 pasos, 0 errores.

## Escenas viejas corridas (dist153-a, todas 0 errores)

prueba_152_desuello, prueba_147_recoleccion, prueba_150_recoleccion, prueba_142_economia, prueba_151_oficios, prueba_147_aprende, prueba_140_mundo, prueba_149_g, prueba_149_rutas, prueba_150_datos_enciclopedia, prueba_150_mundo, prueba_humedales, prueba_146_datos_propios, prueba_146_datos_juego, prueba_141_materiales, prueba_letras, prueba_botones (`BANCO_PAGINAS=recoleccion,comercio`: 235 probados, 0 con error, 16 sin efecto como antes).
Guardianes: `sin_polestar.py` 0, `fabrica.py` 0 cambios, `revisar.py` sin errores, `trampas.py` 0 nuevas, `globales.py` 0, `latidos.py` 0.

## Para el coordinador

- `tools/mapa.py` dice «MAPA atrasado» (también por lo del equipo B): correr `python -I tools/mapa.py` al juntar.
- No corrí `datos.py` (no hay `aprendido.json` con criaturas todavía; cuando Toxic juegue: `.venv/Scripts/python -I tools/aprende.py`, luego `python -I tools/datos.py` y `python -I tools/legal.py --huellas`).
- No toqué `motor/Alfa/Viaje`, `src/Alfa_Viajes` ni `tools/viajes.py`.

## Pendientes

- La ayuda del ajuste `recoleccion.avisoNuevo` sigue diciendo «Al subir Minería o Herboristería…»; ahora también cubre Desuello. Cambiarla con `tools/renombrar_texto.py` (pide traducciones nuevas).
- Las bestias que viste pero no desollaste cuentan como desollables (casi todas lo son en el clásico); si Forever tiene bestias que no se desuellan, saldrían en la vuelta hasta que alguien las desuelle o no. No se aprende «no se desuella» (el juego no lo dice sin el tooltip).
- La vuelta no se dibuja en el mapa como las rutas de nodos (solo la flecha y el destino).
- El aviso de color solo sale si los datos de Alfa ya están cargados (casi siempre lo están si usas guías o Recolección).

## Para revisar en el juego

1. Desuello bajo (1-75): «Subir Desuello» → la flecha dice «Coto 1 de N»; al desollar 6 ahí te lleva al siguiente con un mensaje; un clic en la flecha salta al siguiente.
2. Quédate en un coto sin desollar ni pelear 2 minutos: debe decir «Aquí ya no queda mucho…» y pasar al siguiente. «Parar la vuelta» del aviso y `/alfa recoleccion parar` la detienen y la flecha se va.
3. Pon la flecha en otra cosa (un clic en el mapa o la guía): la vuelta se suelta y lo dice una vez.
4. Mira (blanco o ratón) y desuella una bestia propia de Forever; `/alfa datos` sobre ella o `/dump AlfaNucleoDB.aprende.p[<id>]` debe tener `ct`, `l1`, `l2` y, tras desollarla, `ds = 1`; luego debe poder salir en «Subir Desuello» de su zona.
5. Sube Desuello cazando en una zona que se te va quedando verde: debe salir una vez «¡Desuello N! En X ya casi nada te da puntos…» con «Llévame», y no en plena pelea.
6. Que nada de esto trabe el juego al desollar seguido (en cada subida solo se revisa la lista de criaturas; las zonas se calculan solo cuando cambia lo que te da puntos).

## CHANGELOG

- Español: **Vuelta de caza:** «Subir Desuello» ahora arma una vuelta por los mejores cotos de la zona; al desollar unas cuantas criaturas en uno, la flecha te lleva al siguiente (o salta con un clic en la flecha). Se para con «Parar la vuelta» o `/alfa recoleccion parar`.
- Español: **Las bestias de Forever:** Alfa aprende en el juego qué criaturas propias de Forever son bestias, de qué nivel y si se desuellan, y las suma a «Subir Desuello». La Jauría se lo comparte entre sí.
- Español: **Aviso al subir Desuello:** cuando la zona donde cazas ya casi no te da puntos, o aparece una mejor, un aviso corto con «Llévame».
- English: **Hunting loop:** "Level Skinning" now builds a loop through the best spots in the zone; after you skin a few creatures at one, the arrow takes you to the next (or skips with a click on the arrow). Stop it with "Stop the loop" or `/alfa recoleccion parar`.
- English: **Forever's beasts:** Alfa learns in game which of Forever's own creatures are beasts, their level and whether they can be skinned, and adds them to "Level Skinning". La Jauría shares them with each other.
- English: **Skinning level-up alert:** when the zone you hunt in barely gives you points anymore, or a better one opens up, a short alert with "Take me there".
